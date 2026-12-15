import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [PossessionRepository] sobre a tabela `assets` (os bens).
final class DriftPossessionRepository implements PossessionRepository {
  DriftPossessionRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.assets,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<Assets, PossessionRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<Possession>> watchAll() {
    final query = _database.select(_database.assets)
      ..where((_) => _rows.isVisible())
      ..orderBy([(possession) => OrderingTerm(expression: possession.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toPossession(row)],
    );
  }

  @override
  Future<String> create(PossessionDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _writer.insert(
      _database.assets,
      _editableColumns(draft).copyWith(
        id: Value(id),
        householdId: Value(_householdId),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: const Value(''),
        updatedAt: const Value(''),
      ),
    );
    return id;
  }

  @override
  Future<void> update(String id, PossessionDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _writer.update(_database.assets, id, _editableColumns(draft));
    });
  }

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  static AssetsCompanion _editableColumns(PossessionDraft draft) =>
      AssetsCompanion(
        type: Value(draft.type.code),
        name: Value(draft.name),
        valueCents: Value(draft.value.cents),
        ownerPersonId: Value(draft.ownerPersonId),
      );

  static void _checkIsValid(PossessionDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static Possession _toPossession(PossessionRow row) => Possession(
    id: row.id,
    type: PossessionType.fromCode(row.type),
    name: row.name,
    value: Money.fromCents(row.valueCents),
    ownerPersonId: row.ownerPersonId,
  );
}
