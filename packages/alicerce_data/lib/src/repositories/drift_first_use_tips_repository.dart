import 'package:alicerce_core/alicerce_core.dart';

import '../db/app_database.dart';
import '../db/local_settings_store.dart';

/// [FirstUseTipsRepository] sobre a tabela `settings` (chave `first_use_tips`).
/// As dispensas são só deste computador: não vão para o backup.
final class DriftFirstUseTipsRepository implements FirstUseTipsRepository {
  DriftFirstUseTipsRepository({
    required AppDatabase database,
    DateTime Function() now = DateTime.now,
  }) : _store = LocalSettingsStore(database: database, now: now);

  final LocalSettingsStore _store;

  static const _settingsKey = 'first_use_tips';
  static const _dismissedField = 'dismissed';

  @override
  Stream<Set<String>> watchDismissedTipIds() =>
      _store.watch(_settingsKey).map(_dismissedOf);

  @override
  Future<void> dismiss(String tipId) {
    return _store.update(_settingsKey, (fields) {
      fields[_dismissedField] = [..._dismissedOf(fields), tipId]..sort();
    });
  }

  @override
  Future<void> showAllAgain() {
    return _store.update(
      _settingsKey,
      (fields) => fields.remove(_dismissedField),
    );
  }

  static Set<String> _dismissedOf(Map<String, Object?> fields) {
    final stored = fields[_dismissedField];
    if (stored is! List<Object?>) return {};
    return {
      for (final id in stored)
        if (id is String) id,
    };
  }
}
