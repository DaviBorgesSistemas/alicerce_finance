import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [SubcategoryBudgetRepository] sobre a tabela `subcategory_budget_entries`
/// (ADR 0013). A linha da categoria continua no [BudgetRepository], que este
/// repositório chama para mantê-la igual à soma das subcategorias.
final class DriftSubcategoryBudgetRepository
    implements SubcategoryBudgetRepository {
  DriftSubcategoryBudgetRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    required BudgetRepository categoryBudgets,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _categoryBudgets = categoryBudgets,
       _ids = ids,
       _rows = HouseholdRows(
         database: database,
         writer: writer,
         table: database.subcategoryBudgetEntries,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final BudgetRepository _categoryBudgets;
  final IdGenerator _ids;
  final HouseholdRows<SubcategoryBudgetEntries, SubcategoryBudgetEntryRow>
  _rows;

  @override
  Stream<List<SubcategoryBudgetEntry>> watchEntries() {
    final query = _database.select(_database.subcategoryBudgetEntries)
      ..where((_) => _rows.isVisible());
    return query.watch().map((rows) => [for (final row in rows) _toEntry(row)]);
  }

  @override
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  }) {
    final query = _database.customSelect(
      'SELECT subcategory_id, -SUM(amount_cents) AS spent_cents '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND subcategory_id IS NOT NULL AND date BETWEEN ?2 AND ?3 '
      'GROUP BY subcategory_id',
      variables: [
        Variable(_householdId),
        Variable(toStoredDate(from.firstDay)),
        Variable(toStoredDate(to.lastDay)),
      ],
      readsFrom: {_database.transactions},
    );
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.read<String>('subcategory_id'): Money.fromCents(
            row.read<int>('spent_cents'),
          ),
      },
    );
  }

  @override
  Future<void> save(
    Month month, {
    required String categoryId,
    required Iterable<SubcategoryBudgetDraft> drafts,
  }) async {
    final problems = [for (final draft in drafts) ...draft.problems()];
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));

    return _database.transaction(() async {
      final subcategoryIds = await _subcategoryIdsOf(categoryId);
      final unknown = [
        for (final draft in drafts)
          if (!subcategoryIds.contains(draft.subcategoryId))
            draft.subcategoryId,
      ];
      if (unknown.isNotEmpty) {
        throw ArgumentError('Subcategoria que não é da categoria: $unknown');
      }

      final history = BudgetHistory.ofSubcategories(await watchEntries().first);
      final versionsOfMonth = await _versionIdsBySubcategory(month);
      final newValues = {
        for (final draft in drafts) draft.subcategoryId: draft.values,
      };
      for (final MapEntry(key: subcategoryId, value: values)
          in newValues.entries) {
        if (history.valuesIn(subcategoryId, month) == values) continue;
        await _saveVersion(month, subcategoryId, values, versionsOfMonth);
      }

      final categoryTotal = subcategoryIds
          .map((id) => newValues[id] ?? history.valuesIn(id, month))
          .fold(BudgetValues.zero, (total, values) => total + values);
      await _categoryBudgets.save(month, [
        CategoryBudgetDraft(categoryId: categoryId, values: categoryTotal),
      ]);
    });
  }

  Future<void> _saveVersion(
    Month month,
    String subcategoryId,
    BudgetValues values,
    Map<String, String> versionsOfMonth,
  ) {
    final versionId = versionsOfMonth[subcategoryId];
    if (versionId != null) {
      return _writer.update(
        _database.subcategoryBudgetEntries,
        versionId,
        _valueColumns(values),
      );
    }
    return _writer.insert(
      _database.subcategoryBudgetEntries,
      _valueColumns(values).copyWith(
        id: Value(_ids.newId()),
        householdId: Value(_householdId),
        subcategoryId: Value(subcategoryId),
        effectiveMonth: Value(month.toString()),
        // Os instantes são preenchidos pelo SyncedWriter.
        createdAt: const Value(''),
        updatedAt: const Value(''),
      ),
    );
  }

  /// Todas as subcategorias não excluídas da categoria, inclusive as
  /// arquivadas (que ainda podem ter valores).
  Future<Set<String>> _subcategoryIdsOf(String categoryId) async {
    final subcategories = _database.subcategories;
    final rows =
        await (_database.select(subcategories)..where(
              (row) =>
                  row.householdId.equals(_householdId) &
                  row.deletedAt.isNull() &
                  row.categoryId.equals(categoryId),
            ))
            .get();
    return {for (final row in rows) row.id};
  }

  /// Ids das versões já gravadas em [month], por subcategoria.
  Future<Map<String, String>> _versionIdsBySubcategory(Month month) async {
    final entries = _database.subcategoryBudgetEntries;
    final rows =
        await (_database.select(entries)..where(
              (row) =>
                  _rows.isVisible() &
                  row.effectiveMonth.equals(month.toString()),
            ))
            .get();
    return {for (final row in rows) row.subcategoryId: row.id};
  }

  static SubcategoryBudgetEntriesCompanion _valueColumns(BudgetValues values) =>
      SubcategoryBudgetEntriesCompanion(
        avgCents: Value(values.average.cents),
        goalCents: Value(values.goal.cents),
      );

  static SubcategoryBudgetEntry _toEntry(SubcategoryBudgetEntryRow row) =>
      SubcategoryBudgetEntry(
        subcategoryId: row.subcategoryId,
        effectiveMonth: Month.parse(row.effectiveMonth),
        values: BudgetValues(
          average: Money.fromCents(row.avgCents),
          goal: Money.fromCents(row.goalCents),
        ),
      );
}
