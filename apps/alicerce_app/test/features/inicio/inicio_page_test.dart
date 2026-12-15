import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/inicio/inicio_page.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_controller.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../contas/fake_repositories.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import '../plano/fake_budget_repository.dart';
import '../investimentos/fake_investment_repository.dart';

void main() {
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
  const salario = Category(id: 'c-salario', name: 'Salário', group: renda);
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: obrigatorias,
  );
  final nubank = Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(431839),
  );

  BudgetEntry entry(Category category, int averageCents, int goalCents) =>
      BudgetEntry(
        categoryId: category.id,
        effectiveMonth: Month(2026, 1),
        values: BudgetValues(
          average: Money.fromCents(averageCents),
          goal: Money.fromCents(goalCents),
        ),
      );

  Transaction transaction(
    String id, {
    required int cents,
    required DateTime date,
    String merchant = '',
    String? categoryId,
  }) => Transaction(
    id: id,
    date: date,
    amount: Money.fromCents(cents),
    means: AccountMeans(nubank.id),
    merchant: merchant,
    categoryId: categoryId,
  );

  final healthyPlan = FakeBudgetRepository(
    entries: [entry(salario, 1000000, 1000000), entry(mercado, 700000, 120000)],
    spending: {mercado.id: const Money.fromCents(45990)},
  );

  /// Abre o Início com um roteador mínimo, para os links poderem navegar.
  Future<ProviderContainer> pumpPage(
    WidgetTester tester, {
    required FakeBudgetRepository budgets,
    List<Transaction> transactions = const [],
    List<CreditCard> cards = const [],
    List<StatementTotals> statementTotals = const [],
  }) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/inicio',
      routes: [
        GoRoute(
          path: '/inicio',
          builder: (_, _) => const Scaffold(body: InicioPage()),
        ),
        GoRoute(
          path: '/lancamentos',
          builder: (_, _) => const Scaffold(body: Text('Tela Lançamentos')),
        ),
        GoRoute(
          path: '/plano',
          builder: (_, _) => const Scaffold(body: Text('Tela Plano')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        budgetRepositoryProvider.overrideWithValue(budgets),
        investmentRepositoryProvider.overrideWithValue(
          FakeInvestmentRepository(),
        ),
        categoryRepositoryProvider.overrideWithValue(
          FakeCategoryRepository([salario, mercado]),
        ),
        transactionRepositoryProvider.overrideWithValue(
          FakeTransactionRepository(transactions),
        ),
        accountRepositoryProvider.overrideWithValue(
          FakeAccountRepository([nubank]),
        ),
        creditCardRepositoryProvider.overrideWithValue(
          FakeCreditCardRepository(cards),
        ),
        cardStatementRepositoryProvider.overrideWithValue(
          FakeCardStatementRepository(totals: statementTotals),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 14)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('mostra a nota, a faixa e diz que só um pilar conta por ora', (
    tester,
  ) async {
    await pumpPage(tester, budgets: healthyPlan);

    expect(find.text('Saúde financeira'), findsOneWidget);
    expect(find.text('Excelente'), findsWidgets);
    expect(
      find.text(
        'Por enquanto, a nota considera só Controle do mês. Os outros '
        'pilares chegam na Fase 3.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Muito bom! Os gastos do plano ficam em 70% da renda.'),
      findsOneWidget,
    );
  });

  testWidgets('sem renda no plano, não dá nota e diz o que informar', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 70000, 70000)]),
    );

    expect(find.text('Sem nota'), findsWidgets);
    expect(
      find.text('Informe a renda média no plano para calcular a nota.'),
      findsOneWidget,
    );
  });

  testWidgets('gastando mais do que ganha, alerta e leva ao Plano', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [entry(salario, 1000000, 1000000), entry(mercado, 1150000, 0)],
      ),
    );

    expect(find.textContaining('o plano gasta 15% a mais'), findsOneWidget);

    await tester.tap(find.text('Ajustar plano'));
    await tester.pumpAndSettle();

    expect(find.text('Tela Plano'), findsOneWidget);
  });

  testWidgets('lançamentos sem categoria levam a Lançamentos já filtrado', (
    tester,
  ) async {
    final container = await pumpPage(
      tester,
      budgets: healthyPlan,
      transactions: [
        transaction('l1', cents: -4590, date: DateTime(2026, 12, 3)),
        transaction('l2', cents: -1290, date: DateTime(2026, 12, 9)),
        transaction('l3', cents: -990, date: DateTime(2026, 11, 28)),
      ],
    );

    expect(
      find.textContaining('2 lançamentos deste mês estão sem categoria'),
      findsOneWidget,
    );

    await tester.tap(find.text('Categorizar'));
    await tester.pumpAndSettle();

    expect(find.text('Tela Lançamentos'), findsOneWidget);
    final view = container.read(lancamentosControllerProvider);
    expect(view.month, Month(2026, 12));
    expect(view.filter.onlyUncategorized, isTrue);
  });

  testWidgets('pilar da Fase 3 explica o que vai medir e quando chega', (
    tester,
  ) async {
    await pumpPage(tester, budgets: healthyPlan);

    await tester.tap(find.text('Solidez patrimonial').first);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Chega na Fase 3, com a tela Patrimônio'),
      findsOneWidget,
    );
    expect(find.text('Ainda sem nota'), findsOneWidget);
  });

  testWidgets('cartões do mês, últimos lançamentos e metas do mês', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: healthyPlan,
      transactions: [
        transaction(
          'l1',
          cents: 1000000,
          date: DateTime(2026, 12, 5),
          merchant: 'Salário Ana',
          categoryId: salario.id,
        ),
        transaction(
          'l2',
          cents: -45990,
          date: DateTime(2026, 12, 10),
          merchant: 'Supermercado Rede Top',
          categoryId: mercado.id,
        ),
      ],
    );

    expect(find.text('Entradas em dezembro'), findsOneWidget);
    expect(find.bySemanticsLabel(r'R$ 4.318,39'), findsOneWidget);
    expect(find.text('Ver carteira'), findsOneWidget);
    expect(find.text('Supermercado Rede Top'), findsOneWidget);
    expect(find.text('Salário Ana'), findsOneWidget);
    expect(find.text(r'R$ 460 / R$ 1.200'), findsOneWidget);
  });

  group('próximos vencimentos', () {
    final platinum = CreditCard(
      id: 'cartao-platinum',
      name: 'Nubank Platinum',
      lastFourDigits: '7772',
      limit: const Money.fromCents(1000000),
      billingDays: BillingDays(closingDay: 5, dueDay: 15),
      colorHex: '#820ad1',
    );

    testWidgets('sem compromissos, diz que nada vence', (tester) async {
      await pumpPage(tester, budgets: healthyPlan);

      expect(find.text('Nada vence nos próximos 15 dias.'), findsOneWidget);
    });

    testWidgets('mostra a fatura a pagar e quando vence', (tester) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        cards: [platinum],
        statementTotals: [
          StatementTotals(
            cardId: platinum.id,
            month: Month(2026, 12),
            charged: const Money.fromCents(80000),
            paid: Money.zero,
          ),
        ],
      );

      expect(find.text('Fatura Nubank Platinum •••• 7772'), findsOneWidget);
      expect(find.text('amanhã · fatura fechada'), findsOneWidget);
      expect(find.text('DEZ'), findsOneWidget);
    });

    testWidgets('fatura vencida aparece como atrasada', (tester) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        cards: [platinum],
        statementTotals: [
          StatementTotals(
            cardId: platinum.id,
            month: Month(2026, 11),
            charged: const Money.fromCents(60000),
            paid: Money.zero,
          ),
        ],
      );

      expect(find.text('há 29 dias · atrasada'), findsOneWidget);
    });
  });
}
