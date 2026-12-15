import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [PersonRepository] sobre a tabela `people`.
final class DriftPersonRepository implements PersonRepository {
  DriftPersonRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    DateTime Function() now = DateTime.now,
  }) : _database = database,
       _writer = writer,
       _now = now,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.people,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final DateTime Function() _now;
  final HouseholdRows<People, PersonRow> _rows;

  @override
  Stream<List<Person>> watchAll() {
    final query = _database.select(_database.people)
      ..where((_) => _rows.isVisible())
      ..orderBy([(person) => OrderingTerm(expression: person.sortOrder)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toPerson(row)],
    );
  }

  @override
  Future<void> setBirthDate(String personId, DateTime? birthDate) {
    if (birthDate != null) {
      final problem = Person.birthDateProblem(birthDate, _now());
      if (problem != null) throw ArgumentError(problem);
    }
    return _database.transaction(() async {
      await _rows.findVisible(personId);
      await _writer.update(
        _database.people,
        personId,
        PeopleCompanion(
          birthDate: Value(birthDate == null ? null : toStoredDate(birthDate)),
        ),
      );
    });
  }

  static Person _toPerson(PersonRow row) => Person(
    id: row.id,
    name: row.name,
    kind: row.kind == 'dependente' ? PersonKind.dependent : PersonKind.holder,
    birthDate: row.birthDate == null ? null : parseStoredDate(row.birthDate!),
  );
}
