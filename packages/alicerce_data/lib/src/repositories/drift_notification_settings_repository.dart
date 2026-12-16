import 'package:alicerce_core/alicerce_core.dart';

import '../db/app_database.dart';
import '../db/local_settings_store.dart';

/// [NotificationSettingsRepository] sobre a tabela `settings` (chave
/// `notifications`).
final class DriftNotificationSettingsRepository
    implements NotificationSettingsRepository {
  DriftNotificationSettingsRepository({
    required AppDatabase database,
    DateTime Function() now = DateTime.now,
  }) : _store = LocalSettingsStore(database: database, now: now),
       _now = now;

  final LocalSettingsStore _store;
  final DateTime Function() _now;

  static const _settingsKey = 'notifications';
  static const _systemEnabledField = 'isSystemEnabled';
  static const _notifiedField = 'notified';

  @override
  Stream<NotificationSettings> watch() =>
      _store.watch(_settingsKey).map(_toSettings);

  @override
  Future<NotificationSettings> read() async =>
      _toSettings(await _store.read(_settingsKey));

  @override
  Future<void> saveSystemEnabled({required bool isEnabled}) {
    return _store.update(
      _settingsKey,
      (fields) => fields[_systemEnabledField] = isEnabled,
    );
  }

  @override
  Future<void> markNotified(Iterable<String> keys, DateTime at) {
    final oldestKept = _now().subtract(notifiedKeyRetention);
    return _store.update(_settingsKey, (fields) {
      final notified = _notifiedOf(fields)
        ..removeWhere((_, notifiedAt) => notifiedAt.isBefore(oldestKept));
      for (final key in keys) {
        notified[key] = at;
      }
      fields[_notifiedField] = {
        for (final entry in notified.entries)
          entry.key: entry.value.toUtc().toIso8601String(),
      };
    });
  }

  static NotificationSettings _toSettings(Map<String, Object?> fields) {
    return NotificationSettings(
      isSystemEnabled: fields[_systemEnabledField] != false,
      notifiedKeys: _notifiedOf(fields),
    );
  }

  /// As marcas gravadas; entrada com data ilegível é descartada (o pior
  /// que acontece é avisar de novo).
  static Map<String, DateTime> _notifiedOf(Map<String, Object?> fields) {
    final stored = fields[_notifiedField];
    if (stored is! Map<String, Object?>) return {};
    final notified = <String, DateTime>{};
    for (final entry in stored.entries) {
      final value = entry.value;
      final notifiedAt = value is String ? DateTime.tryParse(value) : null;
      if (notifiedAt != null) notified[entry.key] = notifiedAt;
    }
    return notified;
  }
}
