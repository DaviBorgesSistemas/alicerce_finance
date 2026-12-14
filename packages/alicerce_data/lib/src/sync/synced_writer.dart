import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Tabelas que ficam só neste computador e não passam pela sincronização.
const localOnlyTables = {'settings', 'audit_log', 'sync_outbox', 'sync_peers'};

/// Ponto único de gravação das tabelas sincronizáveis (ADR 0009).
///
/// Cada gravação, numa só transação:
/// 1. preenche `updated_at` (e `created_at` na criação) pelo [SyncClock];
/// 2. registra a linha na `sync_outbox`, para ser enviada aos outros
///    computadores.
///
/// Quem chama nunca preenche esses instantes. Os repositórios gravam só por
/// aqui; o que chega de outros computadores é aplicado por outro caminho,
/// que não passa pela fila de saída.
final class SyncedWriter {
  SyncedWriter(this._database, this._clock);

  final AppDatabase _database;
  final SyncClock _clock;

  /// Cria o escritor com o relógio já depois do maior `updated_at` gravado,
  /// para nunca gerar um instante menor que um existente.
  static Future<SyncedWriter> open(
    AppDatabase database, {
    DateTime Function()? now,
  }) async {
    final clock = SyncClock(now: now);
    final latest = await _latestUpdatedAt(database);
    if (latest != null) clock.observe(parseInstant(latest));
    return SyncedWriter(database, clock);
  }

  /// Põe o relógio depois do maior `updated_at` gravado. Chame depois de
  /// trocar os dados do banco de uma vez (restauração de backup): as linhas
  /// novas podem ter instantes maiores que os do relógio.
  Future<void> catchUpWithDatabase() async {
    final latest = await _latestUpdatedAt(_database);
    if (latest != null) _clock.observe(parseInstant(latest));
  }

  /// Insere uma linha nova. [row] precisa trazer o `id`.
  Future<void> insert<T extends Table, D>(
    TableInfo<T, D> table,
    Insertable<D> row,
  ) => _database.transaction(() async {
    _checkIsSynced(table);
    final columns = row.toColumns(true);
    final id = _idOf(columns);
    final now = _nextInstant();
    columns['created_at'] = Variable(now);
    columns['updated_at'] = Variable(now);

    await _database.into(table).insert(RawValuesInsertable(columns));
    await _recordInOutbox(table, id, now);
  });

  /// Altera a linha [id] com as colunas presentes em [changes].
  /// Lança [StateError] se a linha não existir.
  Future<void> update<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Insertable<D> changes,
  ) => _database.transaction(() async {
    _checkIsSynced(table);
    final now = _nextInstant();
    final columns = changes.toColumns(true)..['updated_at'] = Variable(now);
    await _write(table, id, columns);
    await _recordInOutbox(table, id, now);
  });

  /// Exclusão lógica: a linha some das telas, mas continua existindo para a
  /// exclusão chegar aos outros computadores.
  Future<void> softDelete<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
  ) => _database.transaction(() async {
    _checkIsSynced(table);
    final now = _nextInstant();
    await _write(table, id, {
      'deleted_at': Variable(now),
      'updated_at': Variable(now),
    });
    await _recordInOutbox(table, id, now);
  });

  String _nextInstant() => formatInstant(_clock.tick());

  Future<void> _write<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    Map<String, Expression> columns,
  ) async {
    final idColumn = table.columnsByName['id']! as GeneratedColumn<String>;
    final changedRows = await (_database.update(
      table,
    )..where((_) => idColumn.equals(id))).write(RawValuesInsertable(columns));
    if (changedRows == 0) {
      throw StateError('${table.actualTableName}: linha $id não existe');
    }
  }

  /// Uma entrada por linha: gravar de novo só atualiza o instante, e o envio
  /// lê a versão atual da linha.
  Future<void> _recordInOutbox<T extends Table, D>(
    TableInfo<T, D> table,
    String id,
    String now,
  ) => _database
      .into(_database.syncOutbox)
      .insert(
        SyncOutboxCompanion.insert(
          entity: table.actualTableName,
          entityId: id,
          updatedAt: now,
        ),
        onConflict: DoUpdate(
          (_) => SyncOutboxCompanion(updatedAt: Value(now)),
          target: [_database.syncOutbox.entity, _database.syncOutbox.entityId],
        ),
      );

  static void _checkIsSynced(TableInfo table) {
    if (localOnlyTables.contains(table.actualTableName)) {
      throw ArgumentError(
        '${table.actualTableName} é local e não passa pelo SyncedWriter',
      );
    }
  }

  static String _idOf(Map<String, Expression> columns) {
    final id = columns['id'];
    if (id is Variable<String> && id.value != null) return id.value!;
    throw ArgumentError('A linha precisa trazer o id');
  }

  static Future<String?> _latestUpdatedAt(AppDatabase database) async {
    final syncedTables = database.allTables
        .map((table) => table.actualTableName)
        .where((name) => !localOnlyTables.contains(name));
    final perTable = syncedTables
        .map((name) => 'SELECT MAX(updated_at) AS latest FROM $name')
        .join(' UNION ALL ');
    final row = await database
        .customSelect('SELECT MAX(latest) AS latest FROM ($perTable)')
        .getSingle();
    return row.read<String?>('latest');
  }
}
