import 'dart:convert';

import 'backup_failure.dart';

/// Versão do formato do arquivo de backup. Suba quando o formato mudar de
/// um jeito que versões antigas do app não entendem.
const backupFormatVersion = 1;

/// Maior arquivo de backup aceito ao restaurar.
const maxBackupBytes = 100 * 1024 * 1024;

/// Uma linha de uma tabela: coluna → valor (`int`, `double`, `String` ou
/// `null`), como no banco.
typedef BackupRow = Map<String, Object?>;

/// O conteúdo de um arquivo de backup: todas as tabelas da família, com
/// valores em centavos e datas em ISO-8601, iguais ao banco (ADR 0008).
///
/// ```json
/// { "app": "alicerce", "formatVersion": 1, "schemaVersion": 2,
///   "exportedAt": "2026-12-14T18:00:00.000Z",
///   "tables": { "households": [ {...} ], "transactions": [ {...} ] } }
/// ```
final class BackupDocument {
  BackupDocument({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
  });

  /// Lê e valida o texto de um backup. [currentSchemaVersion] é a versão do
  /// esquema do app: backup de esquema mais novo é recusado.
  ///
  /// Lança [UnreadableBackup], [BackupFromNewerVersion] ou
  /// [InconsistentBackup].
  factory BackupDocument.parse(
    String json, {
    required int currentSchemaVersion,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw const UnreadableBackup();
    }
    if (decoded is! Map<String, Object?> || decoded['app'] != _appName) {
      throw const UnreadableBackup();
    }
    final (formatVersion, schemaVersion) = (
      decoded['formatVersion'],
      decoded['schemaVersion'],
    );
    if (formatVersion is! int || schemaVersion is! int) {
      throw const UnreadableBackup();
    }
    if (formatVersion > backupFormatVersion ||
        schemaVersion > currentSchemaVersion) {
      throw const BackupFromNewerVersion();
    }
    final exportedAt = switch (decoded['exportedAt']) {
      final String text => DateTime.tryParse(text),
      _ => null,
    };
    if (exportedAt == null) throw const UnreadableBackup();

    final document = BackupDocument(
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      tables: _readTables(decoded['tables']),
    );
    document._checkIsConsistent();
    return document;
  }

  static const _appName = 'alicerce';
  static const _householdsTable = 'households';

  final int schemaVersion;
  final DateTime exportedAt;

  /// Nome da tabela → linhas.
  final Map<String, List<BackupRow>> tables;

  /// O texto do arquivo.
  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'app': _appName,
    'formatVersion': backupFormatVersion,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'tables': tables,
  });

  /// A única família do backup.
  BackupRow get household => tables[_householdsTable]!.single;

  /// Resumo para mostrar antes de restaurar.
  BackupPreview get preview => BackupPreview(
    householdName: household['name'] as String? ?? '',
    exportedAt: exportedAt,
    transactionCount: _liveCount('transactions'),
    accountCount: _liveCount('accounts'),
    cardCount: _liveCount('cards'),
  );

  int _liveCount(String table) => [
    for (final row in tables[table] ?? const <BackupRow>[])
      if (row['deleted_at'] == null) row,
  ].length;

  static Map<String, List<BackupRow>> _readTables(Object? raw) {
    if (raw is! Map<String, Object?>) throw const UnreadableBackup();
    return {
      for (final MapEntry(:key, :value) in raw.entries) key: _readRows(value),
    };
  }

  static List<BackupRow> _readRows(Object? raw) {
    if (raw is! List<Object?>) throw const UnreadableBackup();
    return [
      for (final row in raw)
        if (row is Map<String, Object?> && row.values.every(_isStorableValue))
          row
        else
          throw const UnreadableBackup(),
    ];
  }

  static bool _isStorableValue(Object? value) =>
      value == null || value is int || value is double || value is String;

  /// Uma família só, e toda linha pertence a ela.
  void _checkIsConsistent() {
    final households = tables[_householdsTable];
    if (households == null || households.length != 1) {
      throw const InconsistentBackup();
    }
    final householdId = households.single['id'];
    if (householdId is! String) throw const InconsistentBackup();
    for (final MapEntry(:key, :value) in tables.entries) {
      if (key == _householdsTable) continue;
      final belongsToHousehold = value.every(
        (row) => row['household_id'] == householdId,
      );
      if (!belongsToHousehold) throw const InconsistentBackup();
    }
  }
}

/// O que há num backup, em poucos números, para o usuário conferir antes de
/// substituir os dados atuais.
final class BackupPreview {
  const BackupPreview({
    required this.householdName,
    required this.exportedAt,
    required this.transactionCount,
    required this.accountCount,
    required this.cardCount,
  });

  final String householdName;
  final DateTime exportedAt;
  final int transactionCount;
  final int accountCount;
  final int cardCount;
}
