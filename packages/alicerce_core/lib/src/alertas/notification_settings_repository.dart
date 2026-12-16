import 'notification_settings.dart';

/// Onde ficam as preferências e o histórico de avisos deste computador.
abstract interface class NotificationSettingsRepository {
  /// As preferências atuais, e de novo a cada mudança.
  Stream<NotificationSettings> watch();

  Future<NotificationSettings> read();

  Future<void> saveSystemEnabled({required bool isEnabled});

  /// Anota que o Windows já foi avisado de [keys] em [at], e esquece as
  /// marcas mais velhas que [notifiedKeyRetention].
  Future<void> markNotified(Iterable<String> keys, DateTime at);
}
