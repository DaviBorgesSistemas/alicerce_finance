import 'dart:convert';

import 'package:drift/drift.dart';

import 'app_database.dart';

/// Lê e grava, na tabela `settings`, um objeto JSON por chave.
///
/// A tabela é só deste computador: não passa pelo `SyncedWriter`, não tem
/// `deleted_at` e nunca entra na fila de sincronização nem no backup.
final class LocalSettingsStore {
  LocalSettingsStore({
    required AppDatabase database,
    required DateTime Function() now,
  }) : _database = database,
       _now = now;

  final AppDatabase _database;
  final DateTime Function() _now;

  /// Os campos da chave [key], e de novo a cada mudança; vazio se nunca
  /// foi gravada.
  Stream<Map<String, Object?>> watch(String key) {
    return _selectKey(key).watchSingleOrNull().map(_fieldsOf);
  }

  Future<Map<String, Object?>> read(String key) async {
    return _fieldsOf(await _selectKey(key).getSingleOrNull());
  }

  /// Lê o JSON gravado, deixa [change] mexer nele e grava de volta, tudo
  /// numa transação para duas gravações seguidas não se perderem.
  Future<void> update(
    String key,
    void Function(Map<String, Object?> fields) change,
  ) {
    return _database.transaction(() async {
      final fields = await read(key);
      change(fields);
      await _database
          .into(_database.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: key,
              value: jsonEncode(fields),
              updatedAt: _now().toUtc().toIso8601String(),
            ),
          );
    });
  }

  Selectable<Setting> _selectKey(String key) {
    final query = _database.select(_database.settings)
      ..where((setting) => setting.key.equals(key));
    return query;
  }

  static Map<String, Object?> _fieldsOf(Setting? setting) {
    if (setting == null) return {};
    final decoded = jsonDecode(setting.value);
    return decoded is Map<String, Object?> ? decoded : {};
  }
}
