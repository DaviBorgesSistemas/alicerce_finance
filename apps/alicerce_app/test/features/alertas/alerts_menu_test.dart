import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/agenda/agenda_providers.dart';
import 'package:alicerce_app/features/alertas/alert_providers.dart';
import 'package:alicerce_app/features/alertas/widgets/alerts_menu.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_notification_settings_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final today = DateTime(2026, 12, 16);
  late FakeNotificationSettingsRepository settings;

  setUp(() => settings = FakeNotificationSettingsRepository());

  final goalAlert = GoalExceededAlert(
    month: Month(2026, 12),
    categoryId: 'c-mercado',
    categoryName: 'Mercado',
    excess: const Money.fromCents(12000),
  );
  final uncategorizedAlert = UncategorizedTransactionsAlert(
    count: 12,
    today: today,
  );
  final staleAlert = StaleBalancesAlert(count: 1, today: today);

  late GoRouter router;

  Future<void> pumpMenu(
    WidgetTester tester, {
    required AsyncValue<List<AppAlert>> alerts,
  }) async {
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Center(child: AlertsMenu())),
        ),
        GoRoute(path: '/plano', builder: (_, _) => const Text('Tela Plano')),
        GoRoute(path: '/agenda', builder: (_, _) => const Text('Tela Agenda')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appAlertsProvider.overrideWithValue(alerts),
          todayProvider.overrideWithValue(today),
          notificationSettingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
  }

  testWidgets('sem alertas, o sino diz que tudo está em dia', (tester) async {
    await pumpMenu(tester, alerts: const AsyncData([]));

    expect(find.byTooltip('Sem alertas'), findsOneWidget);

    await openMenu(tester);

    expect(find.text('Tudo em dia. Nenhum alerta agora.'), findsOneWidget);
  });

  testWidgets('o sino conta só os alertas que pedem atenção', (tester) async {
    await pumpMenu(
      tester,
      alerts: AsyncData([goalAlert, uncategorizedAlert, staleAlert]),
    );

    expect(find.byTooltip('2 alertas'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a lista traz a frase de cada alerta, com valores', (
    tester,
  ) async {
    await pumpMenu(
      tester,
      alerts: AsyncData([goalAlert, uncategorizedAlert, staleAlert]),
    );

    await openMenu(tester);

    expect(
      find.text('Mercado passou R\$ 120,00 da meta do mês'),
      findsOneWidget,
    );
    expect(find.text('12 lançamentos sem categoria neste mês'), findsOneWidget);
    expect(
      find.text('1 conta sem atualização de saldo há mais de 30 dias'),
      findsOneWidget,
    );
  });

  testWidgets('clicar na meta estourada leva ao Plano', (tester) async {
    await pumpMenu(tester, alerts: AsyncData([goalAlert]));
    await openMenu(tester);

    await tester.tap(find.text('Mercado passou R\$ 120,00 da meta do mês'));
    await tester.pumpAndSettle();

    expect(find.text('Tela Plano'), findsOneWidget);
  });

  testWidgets('"Ver agenda" leva à Agenda', (tester) async {
    await pumpMenu(tester, alerts: const AsyncData([]));
    await openMenu(tester);

    await tester.tap(find.text('Ver agenda'));
    await tester.pumpAndSettle();

    expect(find.text('Tela Agenda'), findsOneWidget);
  });

  testWidgets('desliga o aviso do Windows pelo menu', (tester) async {
    await pumpMenu(tester, alerts: const AsyncData([]));
    await openMenu(tester);

    await tester.tap(find.text('Avisar também pelo Windows'));
    await tester.pumpAndSettle();

    expect((await settings.read()).isSystemEnabled, isFalse);
  });

  testWidgets('enquanto carrega, o menu avisa que está carregando', (
    tester,
  ) async {
    await pumpMenu(tester, alerts: const AsyncLoading());
    await openMenu(tester);

    expect(find.text('Carregando alertas…'), findsOneWidget);
  });

  testWidgets('com erro, o menu diz o que fazer', (tester) async {
    await pumpMenu(
      tester,
      alerts: AsyncError(StateError('falhou'), StackTrace.empty),
    );
    await openMenu(tester);

    expect(
      find.textContaining('Não foi possível calcular os alertas'),
      findsOneWidget,
    );
  });
}
