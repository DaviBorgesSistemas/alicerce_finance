import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final today = DateTime(2026, 12, 16);
  final uncategorized = UncategorizedTransactionsAlert(count: 4, today: today);
  final staleBalances = StaleBalancesAlert(count: 1, today: today);

  test('alerta novo que avisa o sistema vai para o Windows', () {
    final toNotify = alertsToNotify([
      uncategorized,
    ], const NotificationSettings());

    expect(toNotify, [uncategorized]);
  });

  test('alerta que só aparece no sino não vai para o Windows', () {
    final toNotify = alertsToNotify([
      staleBalances,
    ], const NotificationSettings());

    expect(toNotify, isEmpty);
  });

  test('alerta já avisado não é avisado de novo', () {
    final settings = NotificationSettings(
      notifiedKeys: {uncategorized.key: DateTime(2026, 12, 16, 9)},
    );

    expect(alertsToNotify([uncategorized], settings), isEmpty);
  });

  test('com o aviso do Windows desligado, nenhum alerta vai', () {
    const settings = NotificationSettings(isSystemEnabled: false);

    expect(alertsToNotify([uncategorized], settings), isEmpty);
  });

  test('no dia seguinte o aviso de lançamentos sem categoria volta', () {
    final settings = NotificationSettings(
      notifiedKeys: {uncategorized.key: DateTime(2026, 12, 16, 9)},
    );
    final tomorrow = UncategorizedTransactionsAlert(
      count: 4,
      today: DateTime(2026, 12, 17),
    );

    expect(alertsToNotify([tomorrow], settings), [tomorrow]);
  });
}
