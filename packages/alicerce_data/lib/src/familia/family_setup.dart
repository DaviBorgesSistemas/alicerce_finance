import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../seed/default_categories.dart';
import '../sync/synced_writer.dart';

/// Primeira execução: cria a família, os titulares, os dependentes e as
/// categorias padrão, tudo de uma vez. Devolve o id da família.
///
/// Lança [ArgumentError] se o [draft] tiver problemas
/// ([FamilyDraft.problems]).
Future<String> createFamily({
  required AppDatabase database,
  required SyncedWriter writer,
  required IdGenerator ids,
  required FamilyDraft draft,
}) async {
  final problems = draft.problems();
  if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));

  return database.transaction(() async {
    final householdId = ids.newId();
    await writer.insert(
      database.households,
      HouseholdsCompanion.insert(
        id: householdId,
        name: draft.householdName,
        createdAt: '', // os instantes são preenchidos pelo SyncedWriter
        updatedAt: '',
      ),
    );

    final people = [
      for (final name in draft.holders) (name: name, kind: 'titular'),
      for (final name in draft.dependents) (name: name, kind: 'dependente'),
    ];
    for (final (index, person) in people.indexed) {
      await writer.insert(
        database.people,
        PeopleCompanion.insert(
          id: ids.newId(),
          householdId: householdId,
          name: person.name,
          kind: Value(person.kind),
          sortOrder: Value(index),
          createdAt: '',
          updatedAt: '',
        ),
      );
    }

    await seedDefaultCategories(
      database: database,
      writer: writer,
      ids: ids,
      householdId: householdId,
    );
    return householdId;
  });
}

/// A família desta instalação, ou `null` se a primeira execução não terminou
/// (a senha foi criada, mas a família ainda não).
Future<Household?> findHousehold(AppDatabase database) =>
    (database.select(database.households)
          ..where((household) => household.deletedAt.isNull())
          ..orderBy([
            (household) => OrderingTerm(expression: household.createdAt),
          ])
          ..limit(1))
        .getSingleOrNull();
