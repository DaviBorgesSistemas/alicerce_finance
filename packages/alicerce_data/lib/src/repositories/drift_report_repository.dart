import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// [ReportRepository] com as somas feitas no SQL, a partir do índice
/// `transactions_household_date_idx` (família e data, sem excluídos).
///
/// `transfer_id IS NULL` tira as transferências entre contas e os
/// pagamentos de fatura, que não são entrada nem saída da família.
final class DriftReportRepository implements ReportRepository {
  DriftReportRepository({
    required AppDatabase database,
    required String householdId,
  }) : _database = database,
       _householdId = householdId;

  final AppDatabase _database;
  final String _householdId;

  @override
  Stream<List<int>> watchYearsWithTransactions() {
    final query = _database.customSelect(
      'SELECT DISTINCT CAST(substr(date, 1, 4) AS INTEGER) AS year '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND transfer_id IS NULL '
      'ORDER BY year DESC',
      variables: [Variable(_householdId)],
      readsFrom: {_database.transactions},
    );
    return query.watch().map(
      (rows) => [for (final row in rows) row.read<int>('year')],
    );
  }

  @override
  Stream<List<CategoryMonthTotal>> watchCategoryTotals({
    required Month from,
    required Month to,
  }) {
    final query = _database.customSelect(
      'SELECT substr(date, 1, 7) AS month, category_id, '
      '  SUM(MAX(amount_cents, 0)) AS income_cents, '
      '  -SUM(MIN(amount_cents, 0)) AS expense_cents '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND transfer_id IS NULL AND date BETWEEN ?2 AND ?3 '
      'GROUP BY month, category_id',
      variables: _periodVariables(from, to),
      readsFrom: {_database.transactions},
    );
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          CategoryMonthTotal(
            month: Month.parse(row.read<String>('month')),
            categoryId: row.read<String?>('category_id'),
            income: Money.fromCents(row.read<int>('income_cents')),
            expense: Money.fromCents(row.read<int>('expense_cents')),
          ),
      ],
    );
  }

  /// Só as categorias cuja classificação é de entrada; o estorno de uma renda
  /// (valor negativo) desconta.
  @override
  Stream<List<PersonMonthIncome>> watchIncomeByPerson({
    required Month from,
    required Month to,
  }) {
    final query = _database.customSelect(
      'SELECT substr(t.date, 1, 7) AS month, t.person_id AS person_id, '
      '  SUM(t.amount_cents) AS income_cents '
      'FROM transactions t '
      'JOIN categories c ON c.id = t.category_id '
      'JOIN category_groups g ON g.id = c.group_id AND g.kind = \'income\' '
      'WHERE t.household_id = ?1 AND t.deleted_at IS NULL '
      '  AND t.transfer_id IS NULL AND t.date BETWEEN ?2 AND ?3 '
      'GROUP BY month, t.person_id',
      variables: _periodVariables(from, to),
      readsFrom: {
        _database.transactions,
        _database.categories,
        _database.categoryGroups,
      },
    );
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PersonMonthIncome(
            month: Month.parse(row.read<String>('month')),
            personId: row.read<String?>('person_id'),
            income: Money.fromCents(row.read<int>('income_cents')),
          ),
      ],
    );
  }

  /// Parte dos lançamentos do período (pelo índice de data) e chega às tags
  /// pelo índice único `(transaction_id, tag_id)` dos vínculos.
  @override
  Stream<List<TagTotal>> watchTagTotals({
    required Month from,
    required Month to,
  }) {
    final query = _database.customSelect(
      'SELECT tg.name AS name, '
      '  SUM(MAX(t.amount_cents, 0)) AS income_cents, '
      '  -SUM(MIN(t.amount_cents, 0)) AS expense_cents, '
      '  COUNT(*) AS transaction_count '
      'FROM transactions t '
      'JOIN transaction_tags tt '
      '  ON tt.transaction_id = t.id AND tt.deleted_at IS NULL '
      'JOIN tags tg ON tg.id = tt.tag_id AND tg.deleted_at IS NULL '
      'WHERE t.household_id = ?1 AND t.deleted_at IS NULL '
      '  AND t.transfer_id IS NULL AND t.date BETWEEN ?2 AND ?3 '
      'GROUP BY tg.id '
      'ORDER BY expense_cents DESC, tg.name',
      variables: _periodVariables(from, to),
      readsFrom: {
        _database.transactions,
        _database.transactionTags,
        _database.tags,
      },
    );
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          TagTotal(
            name: row.read<String>('name'),
            income: Money.fromCents(row.read<int>('income_cents')),
            expense: Money.fromCents(row.read<int>('expense_cents')),
            transactionCount: row.read<int>('transaction_count'),
          ),
      ],
    );
  }

  List<Variable<Object>> _periodVariables(Month from, Month to) => [
    Variable(_householdId),
    Variable(toStoredDate(from.firstDay)),
    Variable(toStoredDate(to.lastDay)),
  ];
}
