import 'app_alert.dart';

/// Por quanto tempo o app lembra que já avisou de um alerta. Depois disso a
/// marca é apagada (o alerta já saiu do prazo e a lista não cresce sem fim).
const notifiedKeyRetention = Duration(days: 60);

/// Preferências e histórico de avisos do Windows deste computador. Não são
/// sincronizadas: cada computador avisa por si.
final class NotificationSettings {
  const NotificationSettings({
    this.isSystemEnabled = true,
    this.notifiedKeys = const {},
  });

  /// Avisar também pelo Centro de Notificações do Windows? O sino do app
  /// funciona sempre.
  final bool isSystemEnabled;

  /// Alertas que já foram para o Windows ([AppAlert.key]) e quando.
  final Map<String, DateTime> notifiedKeys;

  bool wasNotified(String key) => notifiedKeys.containsKey(key);
}

/// Dos [alerts] de agora, os que ainda precisam ir para o Windows: os que
/// avisam o sistema e ainda não foram avisados. Desligado, nenhum.
List<AppAlert> alertsToNotify(
  List<AppAlert> alerts,
  NotificationSettings settings,
) {
  if (!settings.isSystemEnabled) return const [];
  return [
    for (final alert in alerts)
      if (alert.notifiesSystem && !settings.wasNotified(alert.key)) alert,
  ];
}
