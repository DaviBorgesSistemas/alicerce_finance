import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'transaction_columns.dart' show tagSeparator;

/// [BackupRepository] sobre o banco inteiro: exporta e restaura todas as
/// tabelas sincronizáveis, sem precisar conhecer cada uma (uma tabela nova
/// entra no backup sozinha).
final class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    DateTime Function() now = DateTime.now,
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _now = now;

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final DateTime Function() _now;

  static const _householdsTable = 'households';

  /// Tabelas que vão para o backup: as sincronizáveis. Configurações locais,
  /// histórico e fila de sincronização ficam neste computador.
  List<TableInfo> get _backedUpTables => [
    for (final table in _database.allTables)
      if (!localOnlyTables.contains(table.actualTableName)) table,
  ];

  @override
  Future<BackupDocument> export() async {
    final tables = <String, List<BackupRow>>{};
    for (final table in _backedUpTables) {
      tables[table.actualTableName] = await _rowsOf(table);
    }
    return BackupDocument(
      schemaVersion: currentSchemaVersion,
      exportedAt: _now(),
      tables: tables,
    );
  }

  @override
  Future<void> restore(BackupDocument backup) async {
    final tablesByName = {
      for (final table in _backedUpTables) table.actualTableName: table,
    };
    _checkOnlyKnownTablesAndColumns(backup, tablesByName);
    try {
      await _database.transaction(() async {
        // As linhas se apontam entre si (lançamento → conta); a conferência
        // das referências fica para o fim, quando tudo já está no lugar.
        await _database.customStatement('PRAGMA defer_foreign_keys = ON');
        await _deleteEverything(tablesByName.keys);
        for (final MapEntry(:key, :value) in backup.tables.entries) {
          for (final row in value) {
            await _insertRow(key, row);
          }
        }
        await _checkReferences();
        await _queueEverythingForSync(backup);
      });
    } on BackupFailure {
      rethrow;
    } on Object {
      // O banco recusou os dados (valor fora da regra, referência perdida):
      // a transação desfez tudo e o arquivo é que está com problema.
      throw const InconsistentBackup();
    }
    await _writer.catchUpWithDatabase();
  }

  /// Uma consulta só, com os nomes de conta, cartão, categoria e tags já
  /// juntados.
  @override
  Future<String> exportTransactionsCsv() async {
    final rows = await _database
        .customSelect(
          'SELECT t.date, t.merchant, t.description, t.notes, t.amount_cents, '
          '  t.installment_number, t.installment_total, '
          '  c.name AS category_name, g.name AS group_name, '
          "  COALESCE(a.institution || CASE WHEN a.name <> '' "
          "    THEN ' · ' || a.name ELSE '' END, k.name, '') AS means_name, "
          '  (SELECT group_concat(tag.name, char(31)) '
          '   FROM transaction_tags link JOIN tags tag ON tag.id = link.tag_id '
          '   WHERE link.transaction_id = t.id '
          '     AND link.deleted_at IS NULL AND tag.deleted_at IS NULL'
          '  ) AS joined_tags '
          'FROM transactions t '
          'LEFT JOIN categories c ON c.id = t.category_id '
          'LEFT JOIN category_groups g ON g.id = c.group_id '
          'LEFT JOIN accounts a ON a.id = t.account_id '
          'LEFT JOIN cards k ON k.id = t.card_id '
          'WHERE t.household_id = ?1 AND t.deleted_at IS NULL '
          'ORDER BY t.date, t.id',
          variables: [Variable(_householdId)],
        )
        .get();
    return TransactionsCsv.build([for (final row in rows) _toExportRow(row)]);
  }

  Future<List<BackupRow>> _rowsOf(TableInfo table) async {
    final name = table.actualTableName;
    final ownerColumn = name == _householdsTable ? 'id' : 'household_id';
    final rows = await _database
        .customSelect(
          'SELECT * FROM "$name" WHERE "$ownerColumn" = ?1 ORDER BY id',
          variables: [Variable(_householdId)],
        )
        .get();
    return [for (final row in rows) Map<String, Object?>.of(row.data)];
  }

  /// O arquivo não é confiável: só vira SQL o que bate com uma tabela e uma
  /// coluna que existem. Os valores vão sempre como variáveis vinculadas.
  static void _checkOnlyKnownTablesAndColumns(
    BackupDocument backup,
    Map<String, TableInfo> tablesByName,
  ) {
    for (final MapEntry(:key, :value) in backup.tables.entries) {
      final table = tablesByName[key];
      if (table == null) throw const InconsistentBackup();
      final knownColumns = table.columnsByName.keys.toSet();
      for (final row in value) {
        if (!knownColumns.containsAll(row.keys)) {
          throw const InconsistentBackup();
        }
      }
    }
  }

  Future<void> _deleteEverything(Iterable<String> tableNames) async {
    for (final name in tableNames) {
      await _database.customStatement('DELETE FROM "$name"');
    }
    await _database.customStatement('DELETE FROM sync_outbox');
  }

  Future<void> _insertRow(String tableName, BackupRow row) {
    final columns = row.keys.toList();
    final placeholders = List.filled(columns.length, '?').join(', ');
    final columnList = columns.map((column) => '"$column"').join(', ');
    return _database.customInsert(
      'INSERT INTO "$tableName" ($columnList) VALUES ($placeholders)',
      variables: [for (final column in columns) _variableOf(row[column])],
    );
  }

  static Variable _variableOf(Object? value) => switch (value) {
    null => const Variable<String>(null),
    final int number => Variable<int>(number),
    final double number => Variable<double>(number),
    final String text => Variable<String>(text),
    _ => throw const InconsistentBackup(),
  };

  Future<void> _checkReferences() async {
    final violations = await _database
        .customSelect('PRAGMA foreign_key_check')
        .get();
    if (violations.isNotEmpty) throw const InconsistentBackup();
  }

  /// Os dados restaurados são "gravações" deste computador: ficam na fila
  /// para os outros computadores receberem quando a sincronização existir.
  Future<void> _queueEverythingForSync(BackupDocument backup) async {
    for (final MapEntry(:key, :value) in backup.tables.entries) {
      for (final row in value) {
        await _database
            .into(_database.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                entity: key,
                entityId: row['id']! as String,
                updatedAt: row['updated_at']! as String,
              ),
            );
      }
    }
  }

  static TransactionExportRow _toExportRow(QueryRow row) {
    final number = row.read<int?>('installment_number');
    final total = row.read<int?>('installment_total');
    return TransactionExportRow(
      date: parseStoredDate(row.read<String>('date')),
      merchant: row.read<String>('merchant'),
      description: row.read<String>('description'),
      categoryName: row.read<String?>('category_name') ?? '',
      groupName: row.read<String?>('group_name') ?? '',
      meansName: row.read<String>('means_name'),
      amount: Money.fromCents(row.read<int>('amount_cents')),
      installmentLabel: number == null ? '' : '$number/$total',
      tags: TransactionDraft.normalizeTags(
        row.read<String?>('joined_tags')?.split(tagSeparator) ?? const [],
      ),
      notes: row.read<String?>('notes') ?? '',
    );
  }
}
