import 'package:alicerce_core/alicerce_core.dart';

import 'alert_texts.dart';
import 'system_notifier.dart';

/// Quantos avisos novos viram avisos separados no Windows; acima disso, um
/// só resume todos (para não abrir uma pilha de balões ao abrir o app).
const maxSeparateSystemNotices = 3;

/// Manda para o Windows os alertas que ainda não foram avisados e anota que
/// foram, para o mesmo alerta não voltar a cada vez que o app recalcula.
final class SystemNotificationDispatcher {
  SystemNotificationDispatcher({
    required NotificationSettingsRepository settings,
    required SystemNotifier notifier,
    required DateTime Function() now,
    required void Function(AppAlert alert) onOpenAlert,
  }) : _settings = settings,
       _notifier = notifier,
       _now = now,
       _onOpenAlert = onOpenAlert;

  final NotificationSettingsRepository _settings;
  final SystemNotifier _notifier;
  final DateTime Function() _now;
  final void Function(AppAlert alert) _onOpenAlert;

  /// Avisa os alertas de [alerts] que são novos; devolve quantos avisos
  /// (balões) apareceram.
  Future<int> dispatch(List<AppAlert> alerts) async {
    if (alerts.isEmpty) return 0;
    final toNotify = alertsToNotify(alerts, await _settings.read());
    if (toNotify.isEmpty) return 0;

    // Anota antes de mostrar: se o Windows falhar, o alerta continua no sino
    // e o balão não se repete a cada recálculo.
    await _settings.markNotified([for (final a in toNotify) a.key], _now());

    final notices = _noticesFor(toNotify);
    try {
      for (final notice in notices) {
        await _notifier.show(notice);
      }
    } on SystemNotifierUnavailable {
      return 0;
    }
    return notices.length;
  }

  List<SystemNotice> _noticesFor(List<AppAlert> alerts) {
    if (alerts.length > maxSeparateSystemNotices) {
      return [
        SystemNotice(
          title: 'Alicerce',
          body: AlertTexts.systemSummary(alerts.length),
          // O clique só traz a janela para a frente, onde está o sino.
          onClick: () {},
        ),
      ];
    }
    final today = _now();
    return [
      for (final alert in alerts)
        SystemNotice(
          title: AlertTexts.systemTitle(alert),
          body: AlertTexts.systemBody(alert, today: today),
          onClick: () => _onOpenAlert(alert),
        ),
    ];
  }
}
