import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_page.dart';
import 'package:alicerce_app/features/lancamentos/widgets/transaction_table_header.dart';
import 'package:alicerce_app/ui/app_card.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../categorias/fake_category_catalog.dart';
import '../contas/fake_repositories.dart';
import '../plano/fake_budget_repository.dart';
import 'fake_lancamentos_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  final today = DateTime(2026, 12, 13);

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const renda = CategoryGroup(
    id: 'g-renda',
    name: 'Renda',
    kind: CategoryGroupKind.income,
    colorHex: '#8cc63f',
  );
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    iconName: 'cart',
    group: obrigatorias,
  );
  const salario = Category(
    id: 'c-renda',
    name: 'Renda',
    iconName: 'money',
    group: renda,
  );

  final nubank = Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(331839),
  );
  final inter = Account(
    id: 'conta-inter',
    institution: 'Inter',
    type: AccountType.checking,
    colorHex: '#ff7a00',
    initials: 'IN',
    balance: const Money.fromCents(100000),
  );

  Transaction transaction(
    String id, {
    required int cents,
    required int day,
    String merchant = '',
    String description = '',
    String? categoryId,
    int month = 12,
  }) => Transaction(
    id: id,
    date: DateTime(2026, month, day),
    amount: Money.fromCents(cents),
    means: AccountMeans(nubank.id),
    merchant: merchant,
    description: description,
    categoryId: categoryId,
  );

  final supermercado = transaction(
    'tx-mercado',
    cents: -45990,
    day: 10,
    merchant: 'Supermercado Boa Compra',
    categoryId: mercado.id,
  );
  final salarioDezembro = transaction(
    'tx-salario',
    cents: 850000,
    day: 5,
    description: 'Salário',
    categoryId: salario.id,
  );
  final padaria = transaction(
    'tx-padaria',
    cents: -2500,
    day: 12,
    merchant: 'Padaria Pão Quente',
  );
  final mercadoNovembro = transaction(
    'tx-novembro',
    cents: -30000,
    day: 20,
    month: 11,
    merchant: 'Supermercado',
    categoryId: mercado.id,
  );

  late FakeCategorizationRuleRepository lastRules;

  Future<FakeTransactionRepository> pumpPage(
    WidgetTester tester, {
    List<Transaction> transactions = const [],
    List<Account>? accounts,
    List<Subcategory> subcategories = const [],
    bool shouldFail = false,
    FakeBudgetRepository? budgets,
    Size windowSize = const Size(1440, 1000),
  }) async {
    tester.view.physicalSize = windowSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeTransactionRepository(transactions)
      ..shouldFail = shouldFail;
    final rules = FakeCategorizationRuleRepository();
    lastRules = rules;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana]),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(accounts ?? [nubank, inter]),
          ),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([salario, mercado]),
          ),
          categoryCatalogRepositoryProvider.overrideWithValue(
            FakeCategoryCatalog(
              groups: const [],
              categories: const [],
              subcategories: subcategories,
            ),
          ),
          transactionRepositoryProvider.overrideWithValue(repository),
          if (budgets != null)
            budgetRepositoryProvider.overrideWithValue(budgets),
          categorizationRuleRepositoryProvider.overrideWithValue(rules),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LancamentosPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  double topOf(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('mês vazio explica e oferece o primeiro lançamento', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Dezembro de 2026'), findsOneWidget);
    expect(
      find.textContaining('Nenhum lançamento em dezembro de 2026.'),
      findsOneWidget,
    );
    expect(find.text('Novo lançamento'), findsNWidgets(2));
  });

  testWidgets('sem contas nem cartões, leva ao cadastro deles', (tester) async {
    await pumpPage(tester, accounts: []);

    expect(
      find.textContaining('cadastre primeiro uma conta ou um cartão'),
      findsOneWidget,
    );
    expect(find.text('Ir para Contas e cartões'), findsOneWidget);
  });

  testWidgets('lista o mês com totais, comparação e rodapé', (tester) async {
    await pumpPage(
      tester,
      transactions: [supermercado, salarioDezembro, padaria, mercadoNovembro],
    );

    expect(find.text('Supermercado Boa Compra'), findsOneWidget);
    expect(find.text('Salário'), findsOneWidget);
    expect(find.text('Supermercado'), findsNothing); // é de novembro
    expect(find.bySemanticsLabel(r'R$ 8.500,00'), findsOneWidget);
    expect(find.bySemanticsLabel(r'-R$ 484,90'), findsOneWidget);
    expect(find.text(r'R$ 184,90 a mais que novembro'), findsOneWidget);
    expect(find.text('3 lançamentos'), findsOneWidget);
    expect(find.bySemanticsLabel(r'R$ 8.015,10'), findsOneWidget);
  });

  testWidgets(
    'no celular, os lançamentos viram cartões, sem cabeçalho nem seleção',
    (tester) async {
      await pumpPage(
        tester,
        transactions: [supermercado, salarioDezembro],
        windowSize: const Size(
          390,
          2400,
        ), // alto: a lista só monta o que aparece,
      );

      expect(find.text('Supermercado Boa Compra'), findsOneWidget);
      expect(find.text('Salário'), findsOneWidget);
      expect(find.byType(TransactionTableHeader), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('o aviso de sem categoria filtra e volta a mostrar todos', (
    tester,
  ) async {
    await pumpPage(tester, transactions: [supermercado, padaria]);

    expect(
      find.text('1 lançamento sem categoria em dezembro.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Filtrar'));
    await tester.pumpAndSettle();

    expect(find.text('Padaria Pão Quente'), findsOneWidget);
    expect(find.text('Supermercado Boa Compra'), findsNothing);

    await tester.tap(find.text('Ver todos'));
    await tester.pumpAndSettle();
    expect(find.text('Supermercado Boa Compra'), findsOneWidget);
  });

  testWidgets('busca sem resultado oferece limpar os filtros', (tester) async {
    await pumpPage(tester, transactions: [supermercado, padaria]);

    await tester.tap(find.byTooltip('Mostrar filtros'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'farmácia');
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhum lançamento com os filtros ativos.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Padaria Pão Quente'), findsOneWidget);
  });

  testWidgets('a busca ignora acentos', (tester) async {
    await pumpPage(tester, transactions: [supermercado, padaria]);

    await tester.tap(find.byTooltip('Mostrar filtros'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'pao');
    await tester.pumpAndSettle();

    expect(find.text('Padaria Pão Quente'), findsOneWidget);
    expect(find.text('Supermercado Boa Compra'), findsNothing);
  });

  testWidgets('clicar no título da coluna ordena e inverte', (tester) async {
    await pumpPage(
      tester,
      transactions: [supermercado, salarioDezembro, padaria],
    );
    // Por padrão, pela data: salário (5), mercado (10), padaria (12).
    expect(
      topOf(tester, 'Salário'),
      lessThan(topOf(tester, 'Padaria Pão Quente')),
    );

    await tester.tap(find.bySemanticsLabel('Ordenar por Valor'));
    await tester.pumpAndSettle();
    expect(
      topOf(tester, 'Supermercado Boa Compra'),
      lessThan(topOf(tester, 'Padaria Pão Quente')),
    );
    expect(
      topOf(tester, 'Padaria Pão Quente'),
      lessThan(topOf(tester, 'Salário')),
    );

    await tester.tap(find.bySemanticsLabel(RegExp('Ordenado por Valor')));
    await tester.pumpAndSettle();
    expect(
      topOf(tester, 'Salário'),
      lessThan(topOf(tester, 'Padaria Pão Quente')),
    );
  });

  testWidgets('trocar de mês mostra os lançamentos dele', (tester) async {
    await pumpPage(tester, transactions: [supermercado, mercadoNovembro]);

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pumpAndSettle();

    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(find.text('Supermercado'), findsOneWidget);
    expect(find.text('Supermercado Boa Compra'), findsNothing);
  });

  testWidgets('lança uma saída pelo painel lateral', (tester) async {
    final repository = await pumpPage(tester);

    await tester.tap(
      find.widgetWithText(FilledButton, 'Novo lançamento').first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor'),
      '45,90',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Estabelecimento'),
      'Feira',
    );
    await tester.tap(find.text('Salvar lançamento'));
    await tester.pumpAndSettle();

    final saved = repository.transactions.single;
    expect(saved.amount, const Money.fromCents(-4590));
    expect(saved.date, today);
    expect(saved.means, AccountMeans(nubank.id));
    expect(find.text('Feira'), findsOneWidget);
  });

  group('subcategoria', () {
    const hortifruti = Subcategory(
      id: 's-horti',
      categoryId: 'c-mercado',
      name: 'Hortifrúti',
    );
    const padaria = Subcategory(
      id: 's-padaria',
      categoryId: 'c-mercado',
      name: 'Padaria',
      isArchived: true,
    );
    const streaming = Subcategory(
      id: 's-stream',
      categoryId: 'c-outra',
      name: 'Streaming',
    );

    Future<FakeTransactionRepository> openEdit(
      WidgetTester tester, {
      Transaction? transaction,
    }) async {
      final repository = await pumpPage(
        tester,
        transactions: [transaction ?? supermercado],
        subcategories: [hortifruti, padaria, streaming],
      );
      await tester.tap(find.text('Supermercado Boa Compra'));
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('escolhe uma subcategoria da categoria do lançamento', (
      tester,
    ) async {
      final repository = await openEdit(tester);

      await tester.tap(find.text('Sem subcategoria'));
      await tester.pumpAndSettle();
      expect(find.text('Padaria (arquivada)'), findsNothing);
      expect(find.text('Streaming'), findsNothing);
      await tester.tap(find.text('Hortifrúti').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar lançamento'));
      await tester.pumpAndSettle();

      expect(repository.updates.single.draft.subcategoryId, 's-horti');
    });

    testWidgets('o lançamento que já está numa subcategoria arquivada a '
        'mantém na lista', (tester) async {
      final repository = await openEdit(
        tester,
        transaction: Transaction(
          id: 'tx-mercado',
          date: DateTime(2026, 12, 10),
          amount: const Money.fromCents(-45990),
          means: AccountMeans(nubank.id),
          merchant: 'Supermercado Boa Compra',
          categoryId: mercado.id,
          subcategoryId: 's-padaria',
        ),
      );

      expect(find.text('Padaria (arquivada)'), findsOneWidget);
      await tester.tap(find.text('Salvar lançamento'));
      await tester.pumpAndSettle();

      expect(repository.updates.single.draft.subcategoryId, 's-padaria');
    });

    testWidgets('categoria sem subcategorias não mostra o campo', (
      tester,
    ) async {
      await pumpPage(tester, transactions: [salarioDezembro]);

      await tester.tap(find.text(salarioDezembro.merchant));
      await tester.pumpAndSettle();

      expect(find.text('Subcategoria (opcional)'), findsNothing);
    });
  });

  testWidgets('sem valor nem texto, o painel aponta os campos', (tester) async {
    final repository = await pumpPage(tester);

    await tester.tap(
      find.widgetWithText(FilledButton, 'Novo lançamento').first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar lançamento'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o valor.'), findsOneWidget);
    expect(
      find.text('Informe o estabelecimento ou a descrição.'),
      findsOneWidget,
    );
    expect(repository.transactions, isEmpty);
  });

  testWidgets('transfere entre duas contas', (tester) async {
    final repository = await pumpPage(tester);

    await tester.tap(find.text('Transferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sai da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nubank').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vai para a conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inter').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor'),
      '1.500,00',
    );
    await tester.tap(find.text('Salvar transferência'));
    await tester.pumpAndSettle();

    final transfer = repository.transfers.values.single;
    expect(transfer.fromAccountId, nubank.id);
    expect(transfer.toAccountId, inter.id);
    expect(transfer.amount, const Money.fromCents(150000));
    expect(repository.transactions, hasLength(2));
  });

  testWidgets('seleciona, exclui em massa e desfaz', (tester) async {
    final repository = await pumpPage(
      tester,
      transactions: [supermercado, padaria, salarioDezembro],
    );

    await tester.tap(find.bySemanticsLabel('Selecionar Padaria Pão Quente'));
    await tester.tap(
      find.bySemanticsLabel('Selecionar Supermercado Boa Compra'),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 selecionados'), findsOneWidget);

    await tester.tap(find.text('Excluir 2 lançamentos'));
    await tester.pumpAndSettle();
    expect(repository.transactions.single.id, salarioDezembro.id);
    expect(find.text('2 lançamentos excluídos.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(repository.transactions, hasLength(3));
  });

  testWidgets('categoriza pelo ícone da linha', (tester) async {
    final repository = await pumpPage(tester, transactions: [padaria]);

    await tester.tap(find.byTooltip('Sem categoria · trocar categoria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();

    expect(repository.transactions.single.categoryId, mercado.id);
    expect(find.textContaining('sem categoria em'), findsNothing);
  });

  testWidgets(
    'categorizar oferece os semelhantes de outros meses e guarda a regra',
    (tester) async {
      final padariaOutroMes = transaction(
        'tx-padaria-novembro',
        cents: -1800,
        day: 3,
        month: 11,
        merchant: 'padaria pao quente',
      );
      final repository = await pumpPage(
        tester,
        transactions: [padaria, padariaOutroMes],
      );

      await tester.tap(find.byTooltip('Sem categoria · trocar categoria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mercado'));
      await tester.pumpAndSettle();

      expect(find.text('Aplicar aos semelhantes?'), findsOneWidget);
      expect(
        find.textContaining('mais 1 lançamento sem categoria'),
        findsOneWidget,
      );

      await tester.tap(find.text('Aplicar a 1'));
      await tester.pumpAndSettle();

      expect(
        repository.transactions.map((t) => t.categoryId),
        everyElement(mercado.id),
      );
      expect(lastRules.remembered.values.single, mercado.id);
    },
  );

  testWidgets('recusar os semelhantes não muda nada nem guarda regra', (
    tester,
  ) async {
    final padariaOutroMes = transaction(
      'tx-padaria-novembro',
      cents: -1800,
      day: 3,
      month: 11,
      merchant: 'Padaria Pão Quente',
    );
    final repository = await pumpPage(
      tester,
      transactions: [padaria, padariaOutroMes],
    );

    await tester.tap(find.byTooltip('Sem categoria · trocar categoria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();

    expect(
      repository.transactions.where((t) => t.isUncategorized),
      hasLength(1),
    );
    expect(lastRules.remembered, isEmpty);
  });

  testWidgets('erro ao carregar explica e oferece tentar de novo', (
    tester,
  ) async {
    await pumpPage(tester, shouldFail: true);

    expect(
      find.textContaining('Não foi possível carregar os lançamentos.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  group('previstos', () {
    final internetOutubro = transaction(
      'tx-internet-out',
      cents: -9990,
      day: 15,
      month: 10,
      merchant: 'Vivo Fibra',
      categoryId: mercado.id,
    );
    final internetNovembro = transaction(
      'tx-internet-nov',
      cents: -10990,
      day: 15,
      month: 11,
      merchant: 'Vivo Fibra',
      categoryId: mercado.id,
    );

    testWidgets('mostra o que se repetiu e ainda não foi lançado no mês', (
      tester,
    ) async {
      await pumpPage(
        tester,
        transactions: [internetOutubro, internetNovembro, supermercado],
      );

      expect(find.text('Previstos para dezembro'), findsOneWidget);
      expect(
        find.textContaining('1 recorrência dos meses anteriores'),
        findsOneWidget,
      );
      expect(find.text('Vivo Fibra'), findsNothing);

      await tester.tap(find.text('Mostrar'));
      await tester.pumpAndSettle();

      expect(find.text('Vivo Fibra'), findsOneWidget);
      expect(find.text('média'), findsOneWidget);
    });

    testWidgets('"Lançar" abre o lançamento novo preenchido com a média', (
      tester,
    ) async {
      await pumpPage(tester, transactions: [internetOutubro, internetNovembro]);
      await tester.tap(find.text('Mostrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Lançar'));
      await tester.pumpAndSettle();

      expect(find.text('Novo lançamento'), findsWidgets);
      expect(find.widgetWithText(TextField, '104,90'), findsOneWidget);
      expect(find.widgetWithText(TextField, '15/12/2026'), findsOneWidget);
    });

    testWidgets('"Lançar todos" grava os previstos e oferece desfazer', (
      tester,
    ) async {
      final repository = await pumpPage(
        tester,
        transactions: [internetOutubro, internetNovembro],
      );
      await tester.tap(find.text('Mostrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lançar todos'));
      await tester.pumpAndSettle();

      final launched = repository.transactions.last;
      expect(launched.date, DateTime(2026, 12, 15));
      expect(launched.amount, const Money.fromCents(-10490));
      expect(find.text('1 previsto lançado.'), findsOneWidget);
      expect(find.text('Previstos para dezembro'), findsNothing);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(repository.transactions, hasLength(2));
      expect(find.text('Previstos para dezembro'), findsOneWidget);
    });

    testWidgets('mês passado não tem previstos', (tester) async {
      await pumpPage(tester, transactions: [internetOutubro, internetNovembro]);

      await tester.tap(find.byTooltip('Mês anterior'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Previstos para'), findsNothing);
    });
  });

  testWidgets('o resumo por classificação mostra meta, gasto e o que resta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      transactions: [supermercado],
      budgets: FakeBudgetRepository(
        entries: [
          BudgetEntry(
            categoryId: mercado.id,
            effectiveMonth: Month(2026, 1),
            values: const BudgetValues(
              average: Money.fromCents(100000),
              goal: Money.fromCents(100000),
            ),
          ),
        ],
        spending: {mercado.id: const Money.fromCents(45990)},
      ),
    );

    final card = find.ancestor(
      of: find.text('Resumo por classificação · dezembro de 2026'),
      matching: find.byType(AppCard),
    );
    await tester.ensureVisible(card);
    expect(card, findsOneWidget);
    // R$ 1.000,00 de meta − R$ 459,90 gastos = R$ 540,10.
    expect(
      find.descendant(
        of: card,
        matching: find.bySemanticsLabel(RegExp(r'Restam R\$ 540,10')),
      ),
      findsOneWidget,
    );
    // As categorias ficam recolhidas até a classificação ser aberta.
    expect(
      find.descendant(of: card, matching: find.text('Mercado')),
      findsNothing,
    );
  });

  testWidgets('sem metas nem gastos no mês, o resumo não aparece', (
    tester,
  ) async {
    await pumpPage(tester, budgets: FakeBudgetRepository());

    expect(find.textContaining('Resumo por classificação'), findsNothing);
  });
}
