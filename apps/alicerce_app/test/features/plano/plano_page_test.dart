import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/plano/plano_page.dart';
import 'package:alicerce_app/ui/app_card.dart';
import 'package:alicerce_app/features/plano/widgets/goals_card.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:alicerce_app/features/lancamentos/importacao/statement_file_picker.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../lancamentos/fake_lancamentos_repositories.dart';
import 'fake_budget_repository.dart';
import '../categorias/fake_category_catalog.dart';
import 'fake_household_repository.dart';
import 'fake_subcategory_budget_repository.dart';
import '../investimentos/fake_investment_repository.dart';

void main() {
  /// Os nomes das categorias também aparecem na tabela meta × gasto × restante.
  Finder inGoalsCard(Finder finder) =>
      find.descendant(of: find.byType(GoalsCard), matching: finder);

  setUpAll(() => initializeDateFormatting('pt_BR'));

  const renda = CategoryGroup(
    id: 'g-renda',
    code: 'renda',
    name: 'Renda',
    kind: CategoryGroupKind.income,
    colorHex: '#8cc63f',
  );
  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const neutra = CategoryGroup(
    id: 'g-neutra',
    code: 'neutra',
    name: 'Neutra',
    kind: CategoryGroupKind.neutral,
    colorHex: '#8b918e',
  );
  const salario = Category(id: 'c-salario', name: 'Salário', group: renda);
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: obrigatorias,
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
  const fatura = Category(
    id: 'c-fatura',
    name: 'Pagamento de fatura',
    group: neutra,
  );
  final december = Month(2026, 12);

  BudgetEntry entry(
    Category category,
    int averageCents,
    int goalCents, {
    Month? from,
  }) => BudgetEntry(
    categoryId: category.id,
    effectiveMonth: from ?? Month(2026, 1),
    values: BudgetValues(
      average: Money.fromCents(averageCents),
      goal: Money.fromCents(goalCents),
    ),
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeBudgetRepository budgets,
    FakeHouseholdRepository? household,
    List<Subcategory> subcategories = const [],
    FakeSubcategoryBudgetRepository? subcategoryBudgets,
    StatementFilePicker? filePicker,
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          budgetRepositoryProvider.overrideWithValue(budgets),
          investmentRepositoryProvider.overrideWithValue(
            FakeInvestmentRepository(),
          ),
          householdRepositoryProvider.overrideWithValue(
            household ?? FakeHouseholdRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([salario, mercado, casa, fatura]),
          ),
          categoryCatalogRepositoryProvider.overrideWithValue(
            FakeCategoryCatalog(
              groups: const [],
              categories: const [],
              subcategories: subcategories,
            ),
          ),
          subcategoryBudgetRepositoryProvider.overrideWithValue(
            subcategoryBudgets ?? FakeSubcategoryBudgetRepository(),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 14)),
          if (filePicker != null)
            statementFilePickerProvider.overrideWithValue(filePicker),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: PlanoPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem plano, explica e oferece adicionar a primeira meta', (
    tester,
  ) async {
    await pumpPage(tester, budgets: FakeBudgetRepository());

    expect(find.textContaining('Nenhuma meta neste período'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Adicionar meta'), findsOneWidget);
    expect(find.text('Despesas obrigatórias'), findsOneWidget);
    expect(find.text('Neutra'), findsNothing);
  });

  testWidgets('mostra renda, gastos e o saldo do plano de hoje', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [
          entry(salario, 800000, 800000),
          entry(mercado, 150000, 120000),
        ],
      ),
    );

    expect(find.text('Sobra por mês, pelas médias'), findsOneWidget);
    expect(find.text('Média R\$ 1.500,00 · Meta R\$ 1.200,00'), findsOneWidget);
  });

  testWidgets('cada meta diz quanto resta, quanto passou ou que falta meta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [entry(mercado, 150000, 120000), entry(casa, 50000, 40000)],
        spending: {
          mercado.id: const Money.fromCents(45990),
          casa.id: const Money.fromCents(51000),
          fatura.id: const Money.fromCents(320000),
        },
      ),
    );

    expect(find.text('Mês: R\$ 459,90 (restam R\$ 740,10)'), findsOneWidget);
    expect(find.text('Mês: R\$ 510,00 (passou R\$ 110,00)'), findsOneWidget);
    expect(find.text('Pagamento de fatura'), findsNothing);
  });

  testWidgets('mês passado fica só para consulta', (tester) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 150000, 120000)]),
    );

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pumpAndSettle();

    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(
      find.textContaining('Mês passado: só para consulta'),
      findsOneWidget,
    );
    final addButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Meses passados são só para consulta'),
        matching: find.byType(IconButton),
      ),
    );
    expect(addButton.onPressed, isNull);
  });

  testWidgets('no ano, as setas andam um ano e o gasto é do ano todo', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Anual').last);
    await tester.pumpAndSettle();

    expect(find.text('Ano de 2026'), findsOneWidget);
    expect(budgets.requestedSpending.last, (
      from: Month(2026, 1),
      to: Month(2026, 12),
    ));
    expect(find.textContaining('Meta: R\$ 14.400,00'), findsOneWidget);
  });

  testWidgets(
    'a tabela meta × gasto × restante soma as categorias da classificação',
    (tester) async {
      final budgets = FakeBudgetRepository(
        entries: [entry(mercado, 150000, 120000), entry(casa, 80000, 50000)],
        spending: {
          mercado.id: const Money.fromCents(100000),
          casa.id: const Money.fromCents(60000),
        },
      );
      await pumpPage(tester, budgets: budgets);

      final table = find.ancestor(
        of: find.text('Meta × gasto × restante · dezembro de 2026'),
        matching: find.byType(AppCard),
      );
      expect(table, findsOneWidget);
      // Meta R$ 1.700,00, gasto R$ 1.600,00: restam R$ 100,00 na classificação.
      expect(
        find.descendant(
          of: table,
          matching: find.bySemanticsLabel(RegExp(r'Restam R\$ 100,00')),
        ),
        findsOneWidget,
      );
      // A Casa passou da meta (R$ 600,00 de R$ 500,00).
      expect(
        find.descendant(
          of: table,
          matching: find.bySemanticsLabel(
            RegExp(r'Passou da meta em R\$ 100,00'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: table,
          matching: find.text('Despesas obrigatórias'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('recolher a classificação esconde as categorias dela', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
      spending: {mercado.id: const Money.fromCents(100000)},
    );
    await pumpPage(tester, budgets: budgets);
    final table = find.ancestor(
      of: find.text('Meta × gasto × restante · dezembro de 2026'),
      matching: find.byType(AppCard),
    );
    expect(
      find.descendant(of: table, matching: find.text('Mercado')),
      findsOneWidget,
    );

    final groupName = find.descendant(
      of: table,
      matching: find.text('Despesas obrigatórias'),
    );
    await tester.ensureVisible(groupName);
    await tester.tap(groupName);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: table, matching: find.text('Mercado')),
      findsNothing,
    );
  });

  testWidgets('editar a meta pelo nome aceita conta e grava no mês atual', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(inGoalsCard(find.text('Mercado')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meta mensal'),
      '20*21',
    );
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    final save = budgets.saved.single;
    expect(save.month, december);
    expect(save.drafts.single.values.goal, const Money.fromCents(42000));
    expect(save.drafts.single.values.average, const Money.fromCents(150000));
  });

  testWidgets('editar por classificação em valores anuais grava por mês', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Editar').at(1));
    await tester.pumpAndSettle();
    // O último "Anual" é o do painel, que fica por cima da tela.
    await tester.tap(find.text('Anual').last);
    await tester.pumpAndSettle();

    expect(find.text('18.000,00'), findsOneWidget);
    await tester.enterText(find.text('18.000,00'), '12.000,00');
    await tester.tap(find.text('Salvar médias'));
    await tester.pumpAndSettle();

    final drafts = {
      for (final draft in budgets.saved.single.drafts)
        draft.categoryId: draft.values,
    };
    expect(drafts[mercado.id]!.average, const Money.fromCents(100000));
    expect(drafts[mercado.id]!.goal, const Money.fromCents(120000));
    expect(drafts[casa.id], BudgetValues.zero);
  });

  testWidgets('recalcular usa os 3 meses fechados e não mexe nas metas', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
      spending: {
        mercado.id: const Money.fromCents(459000),
        salario.id: const Money.fromCents(-2400000),
        fatura.id: const Money.fromCents(960000),
      },
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Recalcular médias'));
    await tester.pumpAndSettle();

    expect(
      budgets.requestedSpending,
      contains((from: Month(2026, 9), to: Month(2026, 11))),
    );
    final save = budgets.saved.single;
    expect(save.month, december);
    final drafts = {
      for (final draft in save.drafts) draft.categoryId: draft.values,
    };
    expect(drafts.keys, unorderedEquals([mercado.id, salario.id]));
    expect(drafts[mercado.id]!.average, const Money.fromCents(153000));
    expect(drafts[mercado.id]!.goal, const Money.fromCents(120000));
    expect(drafts[salario.id]!.average, const Money.fromCents(800000));
    expect(
      find.text('2 médias recalculadas com setembro a novembro de 2026.'),
      findsOneWidget,
    );
    expect(find.text('Média R\$ 1.530,00 · Meta R\$ 1.200,00'), findsOneWidget);
  });

  testWidgets('desfazer o recálculo volta as médias de antes', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
      spending: {mercado.id: const Money.fromCents(459000)},
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Recalcular médias'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    final undo = budgets.saved.last;
    expect(undo.month, december);
    expect(undo.drafts.single.values.average, const Money.fromCents(150000));
    expect(find.text('Média R\$ 1.500,00 · Meta R\$ 1.200,00'), findsOneWidget);
  });

  testWidgets('sem lançamentos nos 3 meses, avisa e não grava', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Recalcular médias'));
    await tester.pumpAndSettle();

    expect(budgets.saved, isEmpty);
    expect(
      find.text(
        'Não há lançamentos de setembro a novembro de 2026 para calcular.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('o gráfico compara renda e gastos pelas médias ou pelas metas', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [
          entry(salario, 800000, 800000),
          entry(mercado, 150000, 120000),
          entry(casa, 50000, 40000),
        ],
      ),
    );

    expect(
      find.text(
        'Pelas médias, a renda é de R\$ 8.000,00 e os gastos, '
        'R\$ 2.000,00: sobram R\$ 6.000,00 por mês.',
      ),
      findsOneWidget,
    );
    expect(
      find.byTooltip('Despesas obrigatórias: R\$ 2.000,00 (100% dos gastos)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Com metas'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pelas metas, a renda é de R\$ 8.000,00 e os gastos, '
        'R\$ 1.600,00: sobram R\$ 6.400,00 por mês.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('gastando mais do que ganha, o resumo diz quanto falta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [
          entry(salario, 100000, 100000),
          entry(mercado, 150000, 120000),
        ],
      ),
    );

    expect(find.textContaining('faltam R\$ 500,00 por mês'), findsOneWidget);
  });

  testWidgets('sem plano, o gráfico explica como começar', (tester) async {
    await pumpPage(tester, budgets: FakeBudgetRepository());

    expect(
      find.textContaining('O gráfico aparece quando o plano tiver médias'),
      findsOneWidget,
    );
  });

  testWidgets('mostra a economia ao cumprir as metas, por mês e por ano', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [entry(mercado, 150000, 120000), entry(casa, 50000, 40000)],
      ),
    );

    expect(
      find.text(
        'Ao cumprir as metas, vocês economizam R\$ 400,00 por mês, '
        'R\$ 4.800,00 no ano.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sem meta menor que a média, explica como economizar', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 150000, 150000)]),
    );

    expect(
      find.textContaining('defina metas menores que a média'),
      findsOneWidget,
    );
  });

  testWidgets('mostra a reserva ideal pelos meses e pelas médias essenciais', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [
          entry(salario, 800000, 800000),
          entry(mercado, 150000, 120000),
          entry(casa, 50000, 40000),
        ],
      ),
    );

    expect(
      find.text(
        'De acordo com o estilo de vida atual, a reserva de emergência ideal '
        'é de R\$ 12.000,00 (6 meses de R\$ 2.000,00 em custos essenciais).',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sem médias essenciais, a reserva diz o que preencher', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(salario, 800000, 800000)]),
    );

    expect(
      find.textContaining('para calcular a reserva de emergência ideal'),
      findsOneWidget,
    );
  });

  testWidgets('mudar os meses mostra a nova reserva antes e depois de salvar', (
    tester,
  ) async {
    final household = FakeHouseholdRepository();
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 150000, 120000)]),
      household: household,
    );

    await tester.tap(find.byTooltip('Alterar meses da reserva'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12');
    await tester.pump();

    expect(find.text('R\$ 18.000,00'), findsOneWidget);

    await tester.tap(find.text('Salvar reserva'));
    await tester.pumpAndSettle();

    expect(household.savedEmergencyMonths, [12]);
    expect(
      find.textContaining('R\$ 18.000,00 (12 meses de R\$ 1.500,00'),
      findsOneWidget,
    );
  });

  testWidgets('meses fora de 1 a 36 não são gravados', (tester) async {
    final household = FakeHouseholdRepository();
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 150000, 120000)]),
      household: household,
    );

    await tester.tap(find.byTooltip('Alterar meses da reserva'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Salvar reserva'));
    await tester.pumpAndSettle();

    expect(find.text('Use de 1 a 36 meses.'), findsOneWidget);
    expect(household.savedEmergencyMonths, isEmpty);
  });

  testWidgets('se o plano não carrega, diz o que houve e oferece tentar', (
    tester,
  ) async {
    await pumpPage(tester, budgets: FakeBudgetRepository(failsToLoad: true));

    expect(
      find.textContaining('Não foi possível carregar o plano.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Não foi possível carregar as metas.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Não foi possível carregar o gráfico do plano.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsNWidgets(3));
  });

  group('importar metas da planilha', () {
    Future<PickedStatementFile?> spreadsheetPicker() async =>
        PickedStatementFile(
          name: 'Financeiro 2026.xlsx',
          bytes: File(
            '../../docs/referencia/Financeiro 2026.xlsx',
          ).readAsBytesSync(),
        );

    testWidgets('mostra o que vai mudar e grava as metas ao confirmar', (
      tester,
    ) async {
      final budgets = FakeBudgetRepository();
      await pumpPage(tester, budgets: budgets, filePicker: spreadsheetPicker);

      await tester.tap(find.byTooltip('Importar metas da planilha'));
      await tester.pumpAndSettle();

      expect(find.text('Importar metas da planilha?'), findsOneWidget);
      expect(find.textContaining('metas no plano deste mês'), findsOneWidget);

      await tester.tap(find.text('Importar metas'));
      await tester.pumpAndSettle();

      expect(find.textContaining('metas importadas'), findsOneWidget);
    });

    testWidgets('cancelar a escolha do arquivo não muda nada', (tester) async {
      await pumpPage(
        tester,
        budgets: FakeBudgetRepository(),
        filePicker: () async => null,
      );

      await tester.tap(find.byTooltip('Importar metas da planilha'));
      await tester.pumpAndSettle();

      expect(find.text('Importar metas da planilha?'), findsNothing);
    });

    testWidgets('arquivo que não é a planilha explica o problema', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: FakeBudgetRepository(),
        filePicker: () async => PickedStatementFile(
          name: 'qualquer.xlsx',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
      );

      await tester.tap(find.byTooltip('Importar metas da planilha'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Não consegui abrir esta planilha'),
        findsOneWidget,
      );
    });
  });
}
