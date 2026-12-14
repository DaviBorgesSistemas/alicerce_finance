import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// [PersonRepository] sobre a tabela `people`.
final class DriftPersonRepository implements PersonRepository {
  DriftPersonRepository({
    required AppDatabase database,
    required String householdId,
  }) : _database = database,
       _householdId = householdId;

  final AppDatabase _database;
  final String _householdId;

  @override
  Stream<List<Person>> watchAll() {
    final query = _database.select(_database.people)
      ..where(
        (person) =>
            person.householdId.equals(_householdId) & person.deletedAt.isNull(),
      )
      ..orderBy([(person) => OrderingTerm(expression: person.sortOrder)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toPerson(row)],
    );
  }

  static Person _toPerson(PersonRow row) => Person(
    id: row.id,
    name: row.name,
    kind: row.kind == 'dependente' ? PersonKind.dependent : PersonKind.holder,
  );
}
