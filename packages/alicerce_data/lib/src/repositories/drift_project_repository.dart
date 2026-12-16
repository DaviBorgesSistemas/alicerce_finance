import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [ProjectRepository] sobre a tabela `projects`.
final class DriftProjectRepository implements ProjectRepository {
  DriftProjectRepository({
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
         table: database.projects,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<Projects, ProjectRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<Project>> watchAll() {
    final query = _database.select(_database.projects)
      ..where((_) => _rows.isVisible())
      ..orderBy([(project) => OrderingTerm(expression: project.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toProject(row)],
    );
  }

  @override
  Future<String> create(ProjectDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _writer.insert(
      _database.projects,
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
  Future<void> update(String id, ProjectDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _writer.update(_database.projects, id, _editableColumns(draft));
    });
  }

  @override
  Future<void> setActive(String id, {required bool isActive}) {
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _writer.update(
        _database.projects,
        id,
        ProjectsCompanion(active: Value(isActive ? 1 : 0)),
      );
    });
  }

  @override
  Future<void> setPriorityActive(
    ProjectPriority priority, {
    required bool isActive,
  }) {
    return _database.transaction(() async {
      final rowsToChange =
          await (_database.select(_database.projects)..where(
                (project) =>
                    _rows.isVisible() &
                    project.priority.equals(priority.code) &
                    project.active.equals(isActive ? 0 : 1),
              ))
              .get();
      for (final row in rowsToChange) {
        await _writer.update(
          _database.projects,
          row.id,
          ProjectsCompanion(active: Value(isActive ? 1 : 0)),
        );
      }
    });
  }

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  static ProjectsCompanion _editableColumns(ProjectDraft draft) =>
      ProjectsCompanion(
        categoryId: Value(draft.categoryId),
        name: Value(draft.name),
        targetDate: Value(toStoredDate(draft.targetDate)),
        priority: Value(draft.priority.code),
        targetCents: Value(draft.target.cents),
        allocatedCents: Value(draft.allocated.cents),
        active: Value(draft.isActive ? 1 : 0),
      );

  static void _checkIsValid(ProjectDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static Project _toProject(ProjectRow row) => Project(
    id: row.id,
    name: row.name,
    categoryId: row.categoryId,
    targetDate: parseStoredDate(row.targetDate),
    priority: ProjectPriority.fromCode(row.priority),
    target: Money.fromCents(row.targetCents),
    allocated: Money.fromCents(row.allocatedCents),
    isActive: row.active == 1,
  );
}
