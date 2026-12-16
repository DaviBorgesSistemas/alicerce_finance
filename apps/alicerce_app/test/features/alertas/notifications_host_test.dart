import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/features/alertas/alert_providers.dart';
import 'package:alicerce_app/features/alertas/notifications_host.dart';
import 'package:alicerce_app/features/alertas/system_notifier.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_notification_settings_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final today = DateTime(2026, 12, 16);
  late FakeNotificationSettingsRepository settings;
  late RecordingSystemNotifier notifier;

  setUp(() {
    settings = FakeNotificationSettingsRepository();
    notifier = RecordingSystemNotifier();
  });

  Future<void> pumpHost(
    WidgetTester tester,
    List<AppAlert> alerts, {
    Widget? replaceWith,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          appAlertsProvider.overrideWithValue(AsyncData(alerts)),
          notificationSettingsRepositoryProvider.overrideWithValue(settings),
          systemNotifierProvider.overrideWithValue(notifier),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          home: NotificationsHost(child: replaceWith ?? const SizedBox()),
        ),
      ),
    );
  }

  testWidgets('ao abrir o app, avisa o Windows dos alertas novos', (
    tester,
  ) async {
    await pumpHost(tester, [
      UncategorizedTransactionsAlert(count: 5, today: today),
    ]);
    await tester.pumpAndSettle();

    expect(notifier.shown.single.title, 'Lançamentos sem categoria');
  });

  testWidgets('abrir o app de novo no mesmo dia não repete o aviso', (
    tester,
  ) async {
    final alerts = [UncategorizedTransactionsAlert(count: 5, today: today)];
    await pumpHost(tester, alerts);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await pumpHost(tester, alerts);
    await tester.pumpAndSettle();

    expect(notifier.shown, hasLength(1));
  });

  testWidgets('sem alertas, nenhum aviso aparece', (tester) async {
    await pumpHost(tester, const []);
    await tester.pumpAndSettle();

    expect(notifier.shown, isEmpty);
  });
}
