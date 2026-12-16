import 'package:alicerce_app/app/alicerce_app.dart';
import 'package:alicerce_app/app/session/session.dart';
import 'package:alicerce_app/features/agenda/agenda_providers.dart';
import 'package:alicerce_app/features/ajuda/first_use_tip_providers.dart';
import 'package:alicerce_app/features/alertas/alert_providers.dart';
import 'package:alicerce_app/features/categorias/categories_provider.dart';
import 'package:alicerce_app/features/familia/family_providers.dart';
import 'package:alicerce_app/features/futuro/futuro_providers.dart';
import 'package:alicerce_app/features/futuro/retirement_providers.dart';
import 'package:alicerce_app/features/inicio/inicio_providers.dart';
import 'package:alicerce_app/features/investimentos/investimentos_providers.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_providers.dart';
import 'package:alicerce_app/features/patrimonio/patrimonio_providers.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Controlador que só devolve um estado fixo, para testar as telas sem banco.
class _FixedSession extends SessionController {
  _FixedSession(this.fixed);

  final SessionState fixed;

  @override
  SessionState build() => fixed;
}

/// A tela Início com dados prontos: os streams do banco em memória não
/// emitem dentro do relógio falso dos testes de widget.
final _emptyHomeOverrides = [
  dismissedTipIdsProvider.overrideWith((_) => Stream.value(<String>{})),
  financialHealthProvider.overrideWithValue(
    AsyncData(
      FinancialHealth.assess(
        plan: PlanSummary.of(const [], const {}),
        uncategorizedThisMonth: 0,
        netWorth: NetWorth(
          investments: Money.zero,
          accountsBalance: Money.zero,
          possessions: const [],
          debts: const [],
        ),
        emergencyReserve: const GoalProgress(
          current: Money.zero,
          target: Money.zero,
        ),
        shortTermProjects: const ProjectHorizonSummary(
          horizon: ProjectHorizon.shortTerm,
          projectCount: 0,
          target: Money.zero,
          allocated: Money.zero,
          monthlySaving: Money.zero,
        ),
        retirement: null,
      ),
    ),
  ),
  netWorthSnapshotKeeperProvider.overrideWithValue(null),
  homeMonthSummariesProvider.overrideWithValue(
    const AsyncData((
      current: MonthSummary.empty,
      previous: MonthSummary.empty,
    )),
  ),
  accountsBalanceProvider.overrideWithValue(const AsyncData(Money.zero)),
  portfolioProvider.overrideWithValue(AsyncData(InvestmentPortfolio(const []))),
  homeGoalsProvider.overrideWithValue(const AsyncData([])),
  paymentMeansOptionsProvider.overrideWithValue(const AsyncData([])),
  recentTransactionsProvider.overrideWith((_) => Stream.value(const [])),
  categoriesProvider.overrideWith((_) => Stream.value(const [])),
  projectsProvider.overrideWith((_) => Stream.value(const [])),
  retirementPlanProvider.overrideWith(
    (_) => Stream.value(RetirementPlan.defaults),
  ),
  peopleProvider.overrideWith((_) => Stream.value(const [])),
  householdNameProvider.overrideWith((_) => Stream.value('Família Borges')),
  upcomingEventsProvider.overrideWith((_, _) => const AsyncData([])),
  appAlertsProvider.overrideWithValue(const AsyncData([])),
  notificationSettingsProvider.overrideWith(
    (_) => Stream.value(const NotificationSettings()),
  ),
];

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<void> pumpApp(WidgetTester tester, SessionState session) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(() => _FixedSession(session)),
          ..._emptyHomeOverrides,
        ],
        child: const AlicerceApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem banco, abre na criação da senha', (tester) async {
    await pumpApp(tester, const NeedsPassword());

    expect(find.text('Crie a senha da família'), findsOneWidget);
  });

  testWidgets('com banco bloqueado, pede a senha', (tester) async {
    await pumpApp(tester, const Locked());

    expect(find.text('Bem-vindos de volta'), findsOneWidget);
  });

  testWidgets('aberto, mostra o shell e navega pelo menu', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final writer = await tester.runAsync(() => SyncedWriter.open(database));
    final session = Unlocked(
      OpenConnection(database: database, writer: writer!),
      const Household(
        id: 'h1',
        name: 'Família Borges',
        emergencyMonths: 6,
        monthlyInvestGoalCents: 0,
        createdAt: '',
        updatedAt: '',
      ),
    );

    await pumpApp(tester, session);

    expect(find.textContaining('Família Borges!'), findsOneWidget);
    expect(find.text('Saúde financeira'), findsOneWidget);

    await tester.tap(find.text('Futuro'));
    await tester.pumpAndSettle();

    expect(find.text('Aposentadoria e projetos de vida'), findsWidgets);
    expect(find.text('Nenhum projeto cadastrado ainda.'), findsOneWidget);
  });

  testWidgets('em janela estreita, o menu mostra só ícones', (tester) async {
    tester.view.physicalSize = const Size(1024, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final writer = await tester.runAsync(() => SyncedWriter.open(database));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._emptyHomeOverrides,
          sessionProvider.overrideWith(
            () => _FixedSession(
              Unlocked(
                OpenConnection(database: database, writer: writer!),
                const Household(
                  id: 'h1',
                  name: 'Família',
                  emergencyMonths: 6,
                  monthlyInvestGoalCents: 0,
                  createdAt: '',
                  updatedAt: '',
                ),
              ),
            ),
          ),
        ],
        child: const AlicerceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Patrimônio'), findsNothing);
    expect(find.byTooltip('Patrimônio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
