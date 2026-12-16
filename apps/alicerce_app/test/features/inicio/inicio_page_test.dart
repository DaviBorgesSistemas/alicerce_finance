import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/inicio/inicio_page.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_controller.dart';
import 'package:alicerce_app/ui/format/formatters.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../categorias/fake_category_catalog.dart';
import '../contas/fake_repositories.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import '../plano/fake_budget_repository.dart';
import '../plano/fake_household_repository.dart';
import '../plano/fake_subcategory_budget_repository.dart';
import '../futuro/fake_project_repository.dart';
import '../futuro/fake_retirement_repository.dart';
import '../investimentos/fake_investment_repository.dart';
import '../patrimonio/fake_patrimonio_repositories.dart';
import '../protecao/fake_protection_repositories.dart';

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

  /// Conta sem saldo: o patrimônio fica vazio e o pilar Solidez sem nota.
  final emptyAccount = Account(
    id: 'conta-zerada',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: Money.zero,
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
    List<Possession> possessions = const [],
    List<Debt> debts = const [],
    List<Project> projects = const [],
    List<Investment> investments = const [],
    List<Account> accounts = const [],
    List<Person> people = const [],
    RetirementPlan retirementPlan = RetirementPlan.defaults,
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
          path: '/patrimonio',
          builder: (_, _) => const Scaffold(body: Text('Tela Patrimônio')),
        ),
        GoRoute(
          path: '/investimentos',
          builder: (_, _) => const Scaffold(body: Text('Tela Investimentos')),
        ),
        GoRoute(
          path: '/futuro',
          builder: (_, _) => const Scaffold(body: Text('Tela Futuro')),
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
          FakeInvestmentRepository(investments),
        ),
        householdRepositoryProvider.overrideWithValue(
          FakeHouseholdRepository(),
        ),
        categoryRepositoryProvider.overrideWithValue(
          FakeCategoryRepository([salario, mercado]),
        ),
        categoryCatalogRepositoryProvider.overrideWithValue(
          FakeCategoryCatalog(groups: const [], categories: const []),
        ),
        subcategoryBudgetRepositoryProvider.overrideWithValue(
          FakeSubcategoryBudgetRepository(),
        ),
        transactionRepositoryProvider.overrideWithValue(
          FakeTransactionRepository(transactions),
        ),
        accountRepositoryProvider.overrideWithValue(
          FakeAccountRepository(accounts.isEmpty ? [nubank] : accounts),
        ),
        possessionRepositoryProvider.overrideWithValue(
          FakePossessionRepository(possessions),
        ),
        debtRepositoryProvider.overrideWithValue(FakeDebtRepository(debts)),
        insurancePolicyRepositoryProvider.overrideWithValue(
          FakeInsurancePolicyRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(
          FakeProjectRepository(projects),
        ),
        retirementRepositoryProvider.overrideWithValue(
          FakeRetirementRepository(retirementPlan),
        ),
        personRepositoryProvider.overrideWithValue(
          FakePersonRepository(people),
        ),
        netWorthSnapshotRepositoryProvider.overrideWithValue(
          FakeNetWorthSnapshotRepository(),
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

  testWidgets('mostra a nota, a faixa e diz quais pilares contam por ora', (
    tester,
  ) async {
    await pumpPage(tester, budgets: healthyPlan, accounts: [emptyAccount]);

    expect(find.text('Saúde financeira'), findsOneWidget);
    expect(find.text('Excelente'), findsWidgets);
    expect(
      find.text(
        'A nota considera só Controle do mês, Reservas e objetivos. '
        'Complete os dados dos outros pilares para incluí-los.',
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
      accounts: [emptyAccount],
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

  group('rumo à independência', () {
    // Nasceu em 14/12/1991: tem 35 anos no dia do teste e se aposenta aos 65.
    final ana = Person(
      id: 'ana',
      name: 'Ana',
      kind: PersonKind.holder,
      birthDate: DateTime(1991, 12, 14),
    );
    const desiredIncomePlan = RetirementPlan(
      desiredIncome: Money.fromCents(1000000),
    );
    Investment retirementInvestment(int cents) => Investment(
      id: 'aposentadoria',
      accountId: nubank.id,
      product: 'Previdência',
      assetClass: AssetClass.cdb,
      category: AssetCategory.fixedIncome,
      liquidity: Liquidity.daily,
      goal: InvestmentGoal.financialIndependence,
      balance: Money.fromCents(cents),
      balanceUpdatedAt: DateTime(2026, 12, 1),
    );
    RetirementProjection projectionOf(int investedCents) => simulateRetirement(
      plan: desiredIncomePlan,
      currentAge: 35,
      investedToday: Money.fromCents(investedCents),
    );

    testWidgets('patrimônio abaixo do necessário dá nota, pede o aporte e '
        'leva ao Futuro', (tester) async {
      const investedCents = 1000000;
      final projection = projectionOf(investedCents);
      await pumpPage(
        tester,
        budgets: healthyPlan,
        people: [ana],
        retirementPlan: desiredIncomePlan,
        investments: [retirementInvestment(investedCents)],
      );

      await tester.tap(find.text('Rumo à independência').first);
      await tester.pumpAndSettle();

      final percent = Formatters.percent(projection.fundedRatio);
      expect(
        find.text(
          'O patrimônio projetado representa $percent do necessário para a '
          'independência financeira.',
        ),
        findsOneWidget,
      );
      final monthly = Formatters.money(projection.requiredMonthlyContribution);
      expect(
        find.text(
          'Para chegar lá, invistam cerca de $monthly/mês até os 65 anos.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver futuro'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Futuro'), findsOneWidget);
    });

    testWidgets('patrimônio acima do necessário mostra o valor real, sem '
        'aporte nem ação', (tester) async {
      // Capital necessário de cerca de R$ 2,1 milhões; R$ 1 milhão hoje
      // rende bem mais que isso até os 65 anos.
      const investedCents = 100000000;
      final projection = projectionOf(investedCents);
      expect(projection.fundedRatio, greaterThan(1));
      await pumpPage(
        tester,
        budgets: healthyPlan,
        people: [ana],
        retirementPlan: desiredIncomePlan,
        investments: [retirementInvestment(investedCents)],
      );

      await tester.tap(find.text('Rumo à independência').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          'representa ${Formatters.percent(projection.fundedRatio)} do '
          'necessário',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Para chegar lá'), findsNothing);
      expect(find.text('Ver futuro'), findsNothing);
    });

    testWidgets('sem data de nascimento, pede a data e leva ao Futuro', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        people: [const Person(id: 'ana', name: 'Ana', kind: PersonKind.holder)],
        retirementPlan: desiredIncomePlan,
      );

      await tester.tap(find.text('Rumo à independência').first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Informe a data de nascimento de quem vai se aposentar para '
          'calcular.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Abrir Futuro'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Futuro'), findsOneWidget);
    });

    testWidgets('sem renda desejada, pede a renda e leva ao Futuro', (
      tester,
    ) async {
      await pumpPage(tester, budgets: healthyPlan, people: [ana]);

      await tester.tap(find.text('Rumo à independência').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Defina a renda desejada na aposentadoria para calcular.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Abrir Futuro'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Futuro'), findsOneWidget);
    });
  });

  group('reservas e objetivos', () {
    // O plano gasta R$ 7.000,00 por mês no essencial; a reserva ideal de
    // 6 meses é R$ 42.000,00.
    Investment reserveInvestment(int cents) => Investment(
      id: 'reserva',
      accountId: nubank.id,
      product: 'Tesouro Selic',
      assetClass: AssetClass.cdb,
      category: AssetCategory.fixedIncome,
      liquidity: Liquidity.daily,
      goal: InvestmentGoal.emergencyReserve,
      balance: Money.fromCents(cents),
      balanceUpdatedAt: DateTime(2026, 12, 1),
    );
    Project shortTermProject({
      required int targetCents,
      int allocatedCents = 0,
    }) => Project(
      id: 'viagem',
      name: 'Viagem',
      targetDate: DateTime(2027, 6, 1),
      priority: ProjectPriority.wish,
      target: Money.fromCents(targetCents),
      allocated: Money.fromCents(allocatedCents),
      isActive: true,
    );

    testWidgets('mostra quanto da reserva e dos projetos de curto prazo está '
        'guardado, com as ações', (tester) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        investments: [reserveInvestment(2100000)],
        projects: [
          shortTermProject(targetCents: 2000000, allocatedCents: 500000),
        ],
      );

      await tester.tap(find.text('Reservas e objetivos').first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Vocês possuem 50% da meta de reserva de emergência alocada.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('25% alocado para os projetos de curto prazo (até 2 anos).'),
        findsOneWidget,
      );
      // Nota: 0,5 x 60 + 0,25 x 40 = 40.
      expect(find.textContaining('40/100'), findsOneWidget);
      await tester.tap(find.text('Ver projetos'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Futuro'), findsOneWidget);
    });

    testWidgets('poupança de 6 anos maior que os projetos: mensagem boa', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        investments: [reserveInvestment(2100000)],
        projects: [
          shortTermProject(targetCents: 2000000, allocatedCents: 500000),
        ],
      );

      await tester.tap(find.text('Reservas e objetivos').first);
      await tester.pumpAndSettle();

      // Sobra de R$ 3.000,00 por mês × 72 meses; faltam R$ 15.000,00.
      expect(
        find.text(
          'Vocês pouparão mais do que os projetos consumirão nos próximos 6 '
          'anos: R\$ 216.000,00 de poupança para R\$ 15.000,00 que ainda '
          'faltam guardar.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('projetos que a poupança de 6 anos não cobre: aviso com ação', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        investments: [reserveInvestment(2100000)],
        projects: [shortTermProject(targetCents: 30000000)],
      );

      await tester.tap(find.text('Reservas e objetivos').first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Nos próximos 6 anos, os projetos ainda precisam de R\$ 300.000,00 '
          'e o plano poupa R\$ 216.000,00 nesse período.',
        ),
        findsOneWidget,
      );
      // Uma ação na mensagem dos projetos de curto prazo e outra nesta.
      expect(find.text('Ver projetos'), findsNWidgets(2));
    });

    testWidgets('reserva abaixo da meta leva aos Investimentos', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        investments: [reserveInvestment(2100000)],
      );

      await tester.tap(find.text('Reservas e objetivos').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alocar'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Investimentos'), findsOneWidget);
    });

    testWidgets('reserva cheia e sem projetos: nota máxima e sem ações', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        investments: [reserveInvestment(4200000)],
      );

      await tester.tap(find.text('Reservas e objetivos').first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Vocês possuem 100% da meta de reserva de emergência alocada.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('projetos de curto prazo'), findsNothing);
      expect(find.text('Alocar'), findsNothing);
    });
  });

  group('solidez patrimonial', () {
    final carFinancing = Debt(
      id: 'carro',
      type: DebtType.financing,
      name: 'Financiamento do carro',
      institution: 'Banco do Brasil',
      balance: const Money.fromCents(1000000),
      installment: const Money.fromCents(89000),
    );
    final apartment = Possession(
      id: 'apto',
      type: PossessionType.realEstate,
      name: 'Apartamento',
      value: const Money.fromCents(3000000),
    );

    testWidgets('sem nenhum ativo, pede o cadastro e leva ao Patrimônio', (
      tester,
    ) async {
      await pumpPage(tester, budgets: healthyPlan, accounts: [emptyAccount]);

      await tester.tap(find.text('Solidez patrimonial').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Cadastre contas com saldo, investimentos ou bens'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cadastrar bens'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Patrimônio'), findsOneWidget);
    });

    testWidgets('com dívida, dá nota, avisa do saldo devedor e leva às '
        'dívidas', (tester) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        possessions: [apartment],
        debts: [carFinancing],
      );

      await tester.tap(find.text('Solidez patrimonial').first);
      await tester.pumpAndSettle();

      // Ativos: R$ 4.318,39 nas contas + R$ 30.000,00 do imóvel.
      expect(
        find.textContaining('O saldo devedor é de R\$ 10.000,00'),
        findsOneWidget,
      );
      expect(
        find.textContaining('dos ativos estão gerando renda'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver dívidas'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Patrimônio'), findsOneWidget);
    });

    testWidgets('sem dívidas, comemora', (tester) async {
      await pumpPage(tester, budgets: healthyPlan, possessions: [apartment]);

      await tester.tap(find.text('Solidez patrimonial').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Vocês não têm saldo devedor'),
        findsOneWidget,
      );
    });

    testWidgets('com dois pilares com nota, a nota geral os considera', (
      tester,
    ) async {
      await pumpPage(tester, budgets: healthyPlan, possessions: [apartment]);

      expect(
        find.text(
          'A nota considera só Controle do mês, Solidez patrimonial, Reservas '
          'e objetivos. Complete os dados dos outros pilares para '
          'incluí-los.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('grava a fotografia do patrimônio do mês', (tester) async {
      final container = await pumpPage(
        tester,
        budgets: healthyPlan,
        possessions: [apartment],
        debts: [carFinancing],
      );

      final snapshots =
          container.read(netWorthSnapshotRepositoryProvider)
              as FakeNetWorthSnapshotRepository;
      expect(snapshots.recorded.last.month, Month(2026, 12));
      expect(snapshots.recorded.last.debts, const Money.fromCents(1000000));
    });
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

    testWidgets('a parcela de financiamento aparece com a instituição', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: healthyPlan,
        debts: [
          Debt(
            id: 'carro',
            type: DebtType.financing,
            name: 'Financiamento do carro',
            institution: 'Banco do Brasil',
            balance: const Money.fromCents(1000000),
            installment: const Money.fromCents(89000),
            dueDay: 16,
          ),
        ],
      );

      expect(find.text('Parcela · Financiamento do carro'), findsOneWidget);
      expect(find.text('em 2 dias · Banco do Brasil'), findsOneWidget);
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
