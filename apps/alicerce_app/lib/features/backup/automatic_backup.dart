import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';

import 'backup_files.dart';

/// O que aconteceu na tentativa de cópia automática ao abrir o app.
sealed class AutomaticBackupResult {
  const AutomaticBackupResult();
}

/// Cópia desligada ou ainda dentro do intervalo: nada a fazer.
final class AutomaticBackupNotDue extends AutomaticBackupResult {
  const AutomaticBackupNotDue();
}

final class AutomaticBackupSaved extends AutomaticBackupResult {
  const AutomaticBackupSaved(this.path);

  final String path;
}

/// Não deu para gravar; a [message] já serve para mostrar ao usuário.
final class AutomaticBackupFailed extends AutomaticBackupResult {
  const AutomaticBackupFailed(this.message);

  final String message;
}

/// Grava, ao abrir o app, uma cópia do backup na pasta escolhida quando a
/// última passou de [automaticCopyInterval]. A cópia é sempre protegida pela
/// senha do app, porque a pasta costuma ficar num serviço de nuvem.
final class AutomaticBackup {
  AutomaticBackup({
    required BackupRepository backups,
    required BackupSettingsRepository settings,
    required BackupProtection protection,
    required BackupFiles files,
    required String? password,
    required DateTime Function() now,
  }) : _backups = backups,
       _settings = settings,
       _protection = protection,
       _files = files,
       _password = password,
       _now = now;

  final BackupRepository _backups;
  final BackupSettingsRepository _settings;
  final BackupProtection _protection;
  final BackupFiles _files;
  final String? _password;
  final DateTime Function() _now;

  static const _failureMessage =
      'Não foi possível copiar o backup para a pasta escolhida. Confira se '
      'a pasta ainda existe em "Backup automático".';

  Future<AutomaticBackupResult> runIfDue() async {
    final settings = await _settings.read();
    final folder = settings.automaticCopyFolder;
    final password = _password;
    if (folder == null ||
        !isAutomaticCopyDue(settings: settings, now: _now())) {
      return const AutomaticBackupNotDue();
    }
    if (password == null) return const AutomaticBackupFailed(_failureMessage);

    final now = _now();
    try {
      final backup = await _backups.export();
      final path = await _files.saveTextInFolder(
        folder: folder,
        fileName: backupFileName(now, isProtected: true),
        content: await _protection.protect(backup.toJson(), password: password),
      );
      await _settings.recordBackup(now, isAutomaticCopy: true);
      return AutomaticBackupSaved(path);
    } on Object {
      // Disco, pasta ou nuvem fora do ar não pode derrubar o app: o aviso
      // diz o que fazer e o lembrete da Início continua valendo.
      return const AutomaticBackupFailed(_failureMessage);
    }
  }
}
