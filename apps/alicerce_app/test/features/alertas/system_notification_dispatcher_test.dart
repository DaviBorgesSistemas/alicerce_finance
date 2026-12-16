import 'package:alicerce_app/features/alertas/system_notification_dispatcher.dart';
import 'package:alicerce_app/features/alertas/system_notifier.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fake_notification_settings_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final today = DateTime(2026, 12, 16);
  late FakeNotificationSettingsRepository settings;
  late RecordingSystemNotifier notifier;
  late List<AppAlert> openedAlerts;

  setUp(() {
    settings = FakeNotificationSettingsRepository();
    notifier = RecordingSystemNotifier();
    openedAlerts = [];
  });

  SystemNotificationDispatcher dispatcher([SystemNotifier? custom]) =>
      SystemNotificationDispatcher(
        settings: settings,
        notifier: custom ?? notifier,
        now: () => today,
        onOpenAlert: openedAlerts.add,
      );

  final uncategorized = UncategorizedTransactionsAlert(count: 12, today: today);
  final marketGoal = GoalExceededAlert(
    month: Month(2026, 12),
    categoryId: 'c-mercado',
    categoryName: 'Mercado',
    excess: const Money.fromCents(12000),
  );
  final statement = StatementDueAlert(
    cardId: 'cartao-platinum',
    cardName: 'Nubank Platinum •••• 7772',
    statementMonth: Month(2026, 12),
    dueDate: DateTime(2026, 12, 18),
    remaining: const Money.fromCents(123456),
    daysUntilDue: 2,
    today: today,
  );

  test('alerta novo vira um aviso do Windows com título e texto', () async {
    final shown = await dispatcher().dispatch([marketGoal]);

    expect(shown, 1);
    expect(notifier.shown.single.title, 'Meta estourada');
    expect(
      notifier.shown.single.body,
      'Os gastos com Mercado passaram da meta do mês.',
    );
  });

  test('o aviso do Windows não mostra valores em reais', () async {
    await dispatcher().dispatch([statement]);

    final notice = notifier.shown.single;
    expect(notice.title, 'Fatura vencendo');
    expect(notice.body, 'Fatura Nubank Platinum •••• 7772 vence em 2 dias');
    expect(notice.body, isNot(contains('R\$')));
  });

  test('o mesmo alerta não é avisado duas vezes', () async {
    await dispatcher().dispatch([marketGoal]);

    final shownAgain = await dispatcher().dispatch([marketGoal]);

    expect(shownAgain, 0);
    expect(notifier.shown, hasLength(1));
  });

  test('alerta só do sino não vai para o Windows', () async {
    final staleBalances = StaleBalancesAlert(count: 2, today: today);

    final shown = await dispatcher().dispatch([staleBalances]);

    expect(shown, 0);
    expect(notifier.shown, isEmpty);
  });

  test(
    'com o aviso do Windows desligado, nada é mostrado nem anotado',
    () async {
      settings = FakeNotificationSettingsRepository(isSystemEnabled: false);

      final shown = await dispatcher().dispatch([marketGoal]);

      expect(shown, 0);
      expect((await settings.read()).notifiedKeys, isEmpty);
    },
  );

  test('mais de 3 alertas novos viram um aviso só, com o total', () async {
    final alerts = [
      uncategorized,
      marketGoal,
      statement,
      GoalExceededAlert(
        month: Month(2026, 12),
        categoryId: 'c-lazer',
        categoryName: 'Lazer',
        excess: const Money.fromCents(5000),
      ),
    ];

    final shown = await dispatcher().dispatch(alerts);

    expect(shown, 1);
    expect(
      notifier.shown.single.body,
      'Você tem 4 alertas novos. Abra o Alicerce para ver.',
    );
    expect((await settings.read()).notifiedKeys, hasLength(4));
  });

  test('clicar no aviso abre o alerta que o gerou', () async {
    await dispatcher().dispatch([marketGoal]);

    notifier.shown.single.onClick();

    expect(openedAlerts, [marketGoal]);
  });

  test('se o Windows recusar o aviso, o alerta não é repetido', () async {
    final refusing = RecordingSystemNotifier(isUnavailable: true);

    final shown = await dispatcher(refusing).dispatch([marketGoal]);
    final shownAgain = await dispatcher().dispatch([marketGoal]);

    expect(shown, 0);
    expect(shownAgain, 0);
  });
}
