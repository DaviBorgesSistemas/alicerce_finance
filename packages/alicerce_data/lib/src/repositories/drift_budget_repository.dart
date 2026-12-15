import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [BudgetRepository] sobre a tabela `budget_entries` (versões do plano) e a
/// soma dos lançamentos por categoria.
final class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository({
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
         table: database.budgetEntries,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<BudgetEntries, BudgetEntryRow> _rows;

  /// A tabela é pequena (uma linha por categoria e por mês em que o plano
  /// mudou): as versões vêm todas, e o core escolhe a que vale em cada mês.
  @override
  Stream<List<BudgetEntry>> watchEntries() {
    final query = _database.select(_database.budgetEntries)
      ..where((_) => _rows.isVisible());
    return query.watch().map((rows) => [for (final row in rows) _toEntry(row)]);
  }

  /// Usa o índice `transactions_household_category_date_idx`.
  @override
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  }) {
    final query = _database.customSelect(
      'SELECT category_id, -SUM(amount_cents) AS spent_cents '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND category_id IS NOT NULL AND date BETWEEN ?2 AND ?3 '
      'GROUP BY category_id',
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
          row.read<String>('category_id'): Money.fromCents(
            row.read<int>('spent_cents'),
          ),
      },
    );
  }

  @override
  Future<void> save(Month month, Iterable<CategoryBudgetDraft> drafts) async {
    final problems = [for (final draft in drafts) ...draft.problems()];
    if (problems.isNotEmpty) throw ArgumentError(problems.join(' '));

    return _database.transaction(() async {
      final history = BudgetHistory(await watchEntries().first);
      final versionsOfMonth = await _versionIdsByCategory(month);
      for (final draft in drafts) {
        final current = history.valuesIn(draft.categoryId, month);
        if (current == draft.values) continue;
        final versionId = versionsOfMonth[draft.categoryId];
        if (versionId != null) {
          await _writer.update(
            _database.budgetEntries,
            versionId,
            _valueColumns(draft.values),
          );
        } else {
          await _insertVersion(month, draft);
        }
      }
    });
  }

  /// Ids das versões já gravadas em [month], por categoria.
  Future<Map<String, String>> _versionIdsByCategory(Month month) async {
    final entries = _database.budgetEntries;
    final rows =
        await (_database.select(entries)..where(
              (row) =>
                  _rows.isVisible() &
                  row.effectiveMonth.equals(month.toString()),
            ))
            .get();
    return {for (final row in rows) row.categoryId: row.id};
  }

  Future<void> _insertVersion(Month month, CategoryBudgetDraft draft) =>
      _writer.insert(
        _database.budgetEntries,
        _valueColumns(draft.values).copyWith(
          id: Value(_ids.newId()),
          householdId: Value(_householdId),
          categoryId: Value(draft.categoryId),
          effectiveMonth: Value(month.toString()),
          // Os instantes são preenchidos pelo SyncedWriter.
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );

  static BudgetEntriesCompanion _valueColumns(BudgetValues values) =>
      BudgetEntriesCompanion(
        avgCents: Value(values.average.cents),
        goalCents: Value(values.goal.cents),
      );

  static BudgetEntry _toEntry(BudgetEntryRow row) => BudgetEntry(
    categoryId: row.categoryId,
    effectiveMonth: Month.parse(row.effectiveMonth),
    values: BudgetValues(
      average: Money.fromCents(row.avgCents),
      goal: Money.fromCents(row.goalCents),
    ),
  );
}
