import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [MonthlyGoalSplitRepository] sobre a tabela `monthly_goal_shares`: uma
/// linha por objetivo que já recebeu parte da meta. Objetivo que volta a zero
/// mantém a linha com valor zero, para a sincronização levar a mudança.
final class DriftMonthlyGoalSplitRepository
    implements MonthlyGoalSplitRepository {
  DriftMonthlyGoalSplitRepository({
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
         table: database.monthlyGoalShares,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<MonthlyGoalShares, MonthlyGoalShareRow> _rows;

  @override
  Stream<Map<InvestmentGoal, Money>> watchShares() {
    final query = _database.select(_database.monthlyGoalShares)
      ..where((_) => _rows.isVisible());
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          if (row.amountCents > 0)
            InvestmentGoal.fromCode(row.goal): Money.fromCents(row.amountCents),
      },
    );
  }

  @override
  Future<void> saveShares(Map<InvestmentGoal, Money> shares) {
    return _database.transaction(() async {
      final split = MonthlyGoalSplit(
        total: await _readMonthlyGoal(),
        shares: shares,
      );
      final problem = split.problem;
      if (problem != null) throw ArgumentError(problem);

      final existingByGoal = {
        for (final row in await (_database.select(
          _database.monthlyGoalShares,
        )..where((_) => _rows.isVisible())).get())
          row.goal: row,
      };
      for (final goal in MonthlyGoalSplit.goals) {
        final amount = split.shareOf(goal);
        final existing = existingByGoal[goal.code];
        if (existing == null) {
          if (amount.isPositive) await _insert(goal, amount);
        } else if (existing.amountCents != amount.cents) {
          await _writer.update(
            _database.monthlyGoalShares,
            existing.id,
            MonthlyGoalSharesCompanion(amountCents: Value(amount.cents)),
          );
        }
      }
    });
  }

  Future<Money> _readMonthlyGoal() async {
    final household =
        await (_database.select(_database.households)..where(
              (row) => row.id.equals(_householdId) & row.deletedAt.isNull(),
            ))
            .getSingle();
    return Money.fromCents(household.monthlyInvestGoalCents);
  }

  Future<void> _insert(InvestmentGoal goal, Money amount) => _writer.insert(
    _database.monthlyGoalShares,
    MonthlyGoalSharesCompanion(
      id: Value(_ids.newId()),
      householdId: Value(_householdId),
      goal: Value(goal.code),
      amountCents: Value(amount.cents),
      // Os instantes são preenchidos pelo SyncedWriter.
      createdAt: const Value(''),
      updatedAt: const Value(''),
    ),
  );
}
