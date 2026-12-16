import 'backup_schedule.dart';

/// Onde ficam as preferências e o histórico de backup deste computador.
abstract interface class BackupSettingsRepository {
  /// As preferências atuais, e de novo a cada mudança.
  Stream<BackupSettings> watch();

  Future<BackupSettings> read();

  /// Liga a cópia automática na pasta [folder], ou desliga se for `null`.
  Future<void> saveAutomaticCopyFolder(String? folder);

  /// Anota que um backup foi gravado em [at]. Se foi a cópia automática,
  /// marca também a data dela.
  Future<void> recordBackup(DateTime at, {required bool isAutomaticCopy});
}
