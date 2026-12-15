import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/investimentos/investimentos_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart';
import '../futuro/fake_project_repository.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import '../plano/fake_budget_repository.dart';
import '../plano/fake_household_repository.dart';
import 'fake_investment_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const investimentos = CategoryGroup(
    id: 'g-invest',
    code: 'invest',
    name: 'Investimentos',
    kind: CategoryGroupKind.investment,
    colorHex: '#a7d93c',
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
  const aplicacao = Category(
    id: 'c-aplicacao',
    code: 'aplicacao',
    name: 'Aplicação em investimentos',
    group: investimentos,
  );

  final xp = Account(
    id: 'xp',
    institution: 'XP',
    type: AccountType.investment,
    colorHex: '#111111',
    initials: 'XP',
    balance: Money.zero,
    balanceUpdatedAt: DateTime(2026, 12, 10),
  );

  Investment investment(
    String id,
    String product,
    int cents, {
    InvestmentGoal goal = InvestmentGoal.unallocated,
    AssetClass assetClass = AssetClass.cdb,
  }) => Investment(
    id: id,
    accountId: xp.id,
    product: product,
    assetClass: assetClass,
    category: AssetCategory.fixedIncome,
    liquidity: Liquidity.daily,
    goal: goal,
    balance: Money.fromCents(cents),
    balanceUpdatedAt: DateTime(2026, 12, 1),
  );

  final tesouro = investment(
    'tesouro',
    'Tesouro Selic 2031',
    3000000,
    goal: InvestmentGoal.emergencyReserve,
    assetClass: AssetClass.treasuryBond,
  );
  final cdb = investment('cdb', 'CDB 110% CDI', 1000000);

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeInvestmentRepository investments,
    FakeHouseholdRepository? household,
    FakeProjectRepository? projects,
    Map<String, Money> spending = const {},
  }) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          investmentRepositoryProvider.overrideWithValue(investments),
          householdRepositoryProvider.overrideWithValue(
            household ?? FakeHouseholdRepository(),
          ),
          projectRepositoryProvider.overrideWithValue(
            projects ?? FakeProjectRepository(),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository([xp]),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([casa, aplicacao]),
          ),
          budgetRepositoryProvider.overrideWithValue(
            FakeBudgetRepository(spending: spending),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: InvestimentosPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem ativos, explica e oferece o cadastro', (tester) async {
    await pumpPage(tester, investments: FakeInvestmentRepository());

    expect(find.textContaining('Nenhum ativo na carteira'), findsOneWidget);
    expect(find.text('Cadastrar ativo'), findsOneWidget);
    expect(find.text('Sem meta'), findsOneWidget);
  });

  testWidgets('mostra o total, os objetivos e a carteira em tabela', (
    tester,
  ) async {
    await pumpPage(
      tester,
      investments: FakeInvestmentRepository([tesouro, cdb]),
    );

    expect(find.text('Investimentos totais'), findsOneWidget);
    expect(find.bySemanticsLabel(r'R$ 40.000,00'), findsWidgets);
    expect(find.text('Tesouro Selic 2031'), findsOneWidget);
    expect(find.text('75,0%'), findsOneWidget);
    expect(
      find.textContaining('Ainda falta alocar R\$ 10.000,00'),
      findsOneWidget,
    );
    expect(find.text('Reserva de emergência'), findsWidgets);
  });

  group('projetos de vida', () {
    Project project({
      required DateTime targetDate,
      required int targetCents,
      bool isActive = true,
    }) => Project(
      id: 'projeto-${targetDate.year}',
      name: 'Projeto ${targetDate.year}',
      targetDate: targetDate,
      priority: ProjectPriority.wish,
      target: Money.fromCents(targetCents),
      allocated: Money.fromCents(999999999),
      isActive: isActive,
    );

    testWidgets('a meta de cada prazo é o valor necessário dos projetos '
        'ativos, e o alocado vem da carteira', (tester) async {
      await pumpPage(
        tester,
        investments: FakeInvestmentRepository([
          investment(
            'fundo',
            'Fundo da viagem',
            500000,
            goal: InvestmentGoal.shortTermProjects,
          ),
        ]),
        projects: FakeProjectRepository([
          project(targetDate: DateTime(2027, 6, 1), targetCents: 1500000),
          project(targetDate: DateTime(2027, 9, 1), targetCents: 500000),
          // Inativo e já vencido ficam fora da meta.
          project(
            targetDate: DateTime(2027, 10, 1),
            targetCents: 900000,
            isActive: false,
          ),
          project(targetDate: DateTime(2026, 1, 1), targetCents: 900000),
        ]),
      );

      // Curto prazo: R$ 5.000,00 alocados de R$ 20.000,00 necessários.
      expect(find.textContaining('de R\$ 20.000,00'), findsOneWidget);
      expect(find.text('25% alocado'), findsOneWidget);
    });

    testWidgets('prazo sem projetos mostra só o alocado e leva à tela '
        'Futuro', (tester) async {
      await pumpPage(tester, investments: FakeInvestmentRepository([tesouro]));

      expect(find.textContaining('Prazo sem meta?'), findsOneWidget);
      expect(find.text('Ver projetos'), findsOneWidget);
    });

    testWidgets('se os projetos não carregam, a seção continua mostrando o '
        'alocado', (tester) async {
      await pumpPage(
        tester,
        investments: FakeInvestmentRepository([tesouro]),
        projects: FakeProjectRepository()..shouldFail = true,
      );

      expect(find.text('Projetos de vida'), findsOneWidget);
      expect(find.text('Ver projetos'), findsOneWidget);
    });
  });

  testWidgets('sem nada para alocar, o aviso some', (tester) async {
    await pumpPage(tester, investments: FakeInvestmentRepository([tesouro]));

    expect(find.textContaining('Ainda falta alocar'), findsNothing);
  });

  testWidgets('o resumo mostra as roscas com valores e percentuais', (
    tester,
  ) async {
    await pumpPage(
      tester,
      investments: FakeInvestmentRepository([tesouro, cdb]),
    );

    await tester.tap(find.text('Resumo'));
    await tester.pumpAndSettle();

    expect(find.text('Por categoria'), findsOneWidget);
    expect(find.text('Por classe'), findsOneWidget);
    expect(find.text('Por objetivo'), findsOneWidget);
    expect(find.text('Título público'), findsOneWidget);
    expect(find.text('Renda fixa'), findsOneWidget);
  });

  testWidgets('o progresso do mês compara o investido com a meta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      investments: FakeInvestmentRepository([tesouro]),
      household: FakeHouseholdRepository(
        monthlyInvestmentGoal: const Money.fromCents(150000),
      ),
      spending: {
        aplicacao.id: const Money.fromCents(80000),
        casa.id: const Money.fromCents(500000),
      },
    );

    expect(
      find.textContaining('Investido em dezembro: R\$ 800,00 de R\$ 1.500,00'),
      findsOneWidget,
    );
  });

  testWidgets('sem meta mensal, convida a criar uma e salva', (tester) async {
    final household = FakeHouseholdRepository();
    await pumpPage(
      tester,
      investments: FakeInvestmentRepository([tesouro]),
      household: household,
    );

    await tester.tap(find.text('Criar meta'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quanto investir por mês?'),
      '1500,00',
    );
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    expect(household.savedMonthlyInvestmentGoals, [
      const Money.fromCents(150000),
    ]);
  });

  testWidgets('trocar o objetivo na linha grava na hora', (tester) async {
    final investments = FakeInvestmentRepository([cdb]);
    await pumpPage(tester, investments: investments);

    await tester.tap(find.text('Não alocado').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Independência financeira').last);
    await tester.pumpAndSettle();

    expect(
      investments.investments.single.goal,
      InvestmentGoal.financialIndependence,
    );
  });

  testWidgets('registra um aporte pelo botão Movimentar', (tester) async {
    final investments = FakeInvestmentRepository([cdb]);
    await pumpPage(tester, investments: investments);

    await tester.tap(find.text('Movimentar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor'),
      '2500,00',
    );
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();

    final (id, movement) = investments.movements.single;
    expect(id, 'cdb');
    expect(movement.kind, MovementKind.contribution);
    expect(movement.amount, const Money.fromCents(250000));
    expect(movement.ledgerAccountId, 'xp');
    expect(
      investments.investments.single.balance,
      const Money.fromCents(1250000),
    );
  });

  testWidgets('resgate maior que o saldo mostra o problema no campo', (
    tester,
  ) async {
    final investments = FakeInvestmentRepository([cdb]);
    await pumpPage(tester, investments: investments);

    await tester.tap(find.text('Movimentar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aporte (aplicar)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resgate (retirar)').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor'),
      '10000,01',
    );
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();

    expect(
      find.text('O resgate é maior que o saldo do ativo.'),
      findsOneWidget,
    );
    expect(investments.movements, isEmpty);
  });

  testWidgets('cadastra um ativo novo', (tester) async {
    final investments = FakeInvestmentRepository();
    await pumpPage(tester, investments: investments);

    await tester.tap(find.text('Novo ativo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Produto'),
      'LCI 95% CDI',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saldo atual'),
      '5000,00',
    );
    await tester.tap(find.text('Salvar ativo'));
    await tester.pumpAndSettle();

    final created = investments.investments.single;
    expect(created.product, 'LCI 95% CDI');
    expect(created.accountId, 'xp');
    expect(created.balance, const Money.fromCents(500000));
  });

  testWidgets('produto em branco mostra o problema e não grava', (
    tester,
  ) async {
    final investments = FakeInvestmentRepository();
    await pumpPage(tester, investments: investments);

    await tester.tap(find.text('Novo ativo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar ativo'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o nome do produto.'), findsOneWidget);
    expect(investments.investments, isEmpty);
  });

  testWidgets('excluir tira o ativo da carteira e oferece Desfazer', (
    tester,
  ) async {
    final investments = FakeInvestmentRepository([cdb]);
    await pumpPage(tester, investments: investments);

    await tester.tap(find.byTooltip('Editar CDB 110% CDI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(investments.investments, isEmpty);
    expect(find.text('Desfazer'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(investments.investments, hasLength(1));
  });

  testWidgets('falha ao carregar mostra o erro com como tentar de novo', (
    tester,
  ) async {
    final investments = FakeInvestmentRepository()..shouldFail = true;
    await pumpPage(tester, investments: investments);

    expect(
      find.textContaining('Não foi possível carregar a carteira.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsWidgets);
  });

  testWidgets('com dois meses de histórico, desenha a evolução', (
    tester,
  ) async {
    final investments = FakeInvestmentRepository([tesouro])
      ..seedHistory([
        InvestmentBalance(
          investmentId: 'tesouro',
          date: DateTime(2026, 11, 20),
          balance: const Money.fromCents(2900000),
        ),
        InvestmentBalance(
          investmentId: 'tesouro',
          date: DateTime(2026, 12, 10),
          balance: const Money.fromCents(3000000),
        ),
      ]);
    await pumpPage(tester, investments: investments);

    expect(find.text('Evolução da carteira'), findsOneWidget);
    expect(
      find.textContaining('De novembro de 2026 a dezembro de 2026'),
      findsOneWidget,
    );
  });
}
