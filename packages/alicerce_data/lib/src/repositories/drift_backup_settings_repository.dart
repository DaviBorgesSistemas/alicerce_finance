import 'package:alicerce_core/alicerce_core.dart';

import '../db/app_database.dart';
import '../db/local_settings_store.dart';

/// [BackupSettingsRepository] sobre a tabela `settings` (chave `backup`).
final class DriftBackupSettingsRepository implements BackupSettingsRepository {
  DriftBackupSettingsRepository({
    required AppDatabase database,
    DateTime Function() now = DateTime.now,
  }) : _store = LocalSettingsStore(database: database, now: now);

  final LocalSettingsStore _store;

  static const _settingsKey = 'backup';
  static const _folderField = 'automaticCopyFolder';
  static const _lastBackupField = 'lastBackupAt';
  static const _lastCopyField = 'lastAutomaticCopyAt';

  @override
  Stream<BackupSettings> watch() => _store.watch(_settingsKey).map(_toSettings);

  @override
  Future<BackupSettings> read() async =>
      _toSettings(await _store.read(_settingsKey));

  @override
  Future<void> saveAutomaticCopyFolder(String? folder) {
    final cleanFolder = folder?.trim();
    return _store.update(
      _settingsKey,
      (fields) => cleanFolder == null || cleanFolder.isEmpty
          ? fields.remove(_folderField)
          : fields[_folderField] = cleanFolder,
    );
  }

  @override
  Future<void> recordBackup(DateTime at, {required bool isAutomaticCopy}) {
    final instant = at.toUtc().toIso8601String();
    return _store.update(_settingsKey, (fields) {
      fields[_lastBackupField] = instant;
      if (isAutomaticCopy) fields[_lastCopyField] = instant;
    });
  }

  static BackupSettings _toSettings(Map<String, Object?> fields) {
    return BackupSettings(
      automaticCopyFolder: fields[_folderField] as String?,
      lastBackupAt: _instantOf(fields[_lastBackupField]),
      lastAutomaticCopyAt: _instantOf(fields[_lastCopyField]),
    );
  }

  static DateTime? _instantOf(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
