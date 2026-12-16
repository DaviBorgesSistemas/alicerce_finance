import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';

/// [HouseholdRepository] sobre a tabela `households`, só a linha da família
/// aberta.
final class DriftHouseholdRepository implements HouseholdRepository {
  DriftHouseholdRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
  }) : _database = database,
       _writer = writer,
       _householdId = householdId;

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;

  @override
  Stream<String> watchName() {
    final query = _database.select(_database.households)
      ..where(
        (household) =>
            household.id.equals(_householdId) & household.deletedAt.isNull(),
      );
    return query.watchSingle().map((household) => household.name);
  }

  @override
  Future<void> saveName(String name) async {
    final problem = FamilyDraft.householdNameProblem(name);
    if (problem != null) throw ArgumentError(problem);
    await _writer.update(
      _database.households,
      _householdId,
      HouseholdsCompanion(name: Value(name.trim())),
    );
  }

  @override
  Stream<int> watchEmergencyMonths() {
    final query = _database.select(_database.households)
      ..where(
        (household) =>
            household.id.equals(_householdId) & household.deletedAt.isNull(),
      );
    return query.watchSingle().map((household) => household.emergencyMonths);
  }

  @override
  Future<void> saveEmergencyMonths(int months) async {
    final problem = EmergencyReserve.monthsProblem(months);
    if (problem != null) throw ArgumentError(problem);
    await _writer.update(
      _database.households,
      _householdId,
      HouseholdsCompanion(emergencyMonths: Value(months)),
    );
  }

  @override
  Stream<Money> watchMonthlyInvestmentGoal() {
    final query = _database.select(_database.households)
      ..where(
        (household) =>
            household.id.equals(_householdId) & household.deletedAt.isNull(),
      );
    return query.watchSingle().map(
      (household) => Money.fromCents(household.monthlyInvestGoalCents),
    );
  }

  @override
  Future<void> saveMonthlyInvestmentGoal(Money goal) async {
    if (goal.isNegative) {
      throw ArgumentError('A meta de investimento não pode ser negativa.');
    }
    await _writer.update(
      _database.households,
      _householdId,
      HouseholdsCompanion(monthlyInvestGoalCents: Value(goal.cents)),
    );
  }
}
