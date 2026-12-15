import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [RetirementRepository] sobre a tabela `retirement_plans`: uma linha por
/// família, criada na primeira vez que ela salva a meta.
final class DriftRetirementRepository implements RetirementRepository {
  DriftRetirementRepository({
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
         table: database.retirementPlans,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<RetirementPlans, RetirementPlanRow> _rows;

  @override
  Stream<RetirementPlan> watchPlan() {
    final query = _database.select(_database.retirementPlans)
      ..where((_) => _rows.isVisible());
    return query.watch().map(
      (rows) => rows.isEmpty ? RetirementPlan.defaults : _toPlan(rows.first),
    );
  }

  @override
  Future<void> save(RetirementPlan plan) {
    final problems = plan.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
    return _database.transaction(() async {
      await _checkReferencePersonExists(plan.referencePersonId);
      final existing = await (_database.select(
        _database.retirementPlans,
      )..where((_) => _rows.isVisible())).getSingleOrNull();
      if (existing == null) {
        await _insert(plan);
      } else {
        await _writer.update(
          _database.retirementPlans,
          existing.id,
          _editableColumns(plan),
        );
      }
    });
  }

  Future<void> _insert(RetirementPlan plan) => _writer.insert(
    _database.retirementPlans,
    _editableColumns(plan).copyWith(
      id: Value(_ids.newId()),
      householdId: Value(_householdId),
      // Os instantes são preenchidos pelo SyncedWriter.
      createdAt: const Value(''),
      updatedAt: const Value(''),
    ),
  );

  Future<void> _checkReferencePersonExists(String? personId) async {
    if (personId == null) return;
    final person =
        await (_database.select(_database.people)..where(
              (row) =>
                  row.id.equals(personId) &
                  row.householdId.equals(_householdId) &
                  row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (person == null) throw StateError('pessoa $personId não existe');
  }

  static RetirementPlansCompanion _editableColumns(RetirementPlan plan) =>
      RetirementPlansCompanion(
        referencePersonId: Value(plan.referencePersonId),
        retireAge: Value(plan.retireAge),
        lifeExpectancy: Value(plan.lifeExpectancy),
        desiredIncomeCents: Value(plan.desiredIncome.cents),
        otherIncomeCents: Value(plan.otherIncome.cents),
        monthlyContributionCents: Value(plan.monthlyContribution.cents),
        realRateBp: Value(plan.realRateBp),
      );

  static RetirementPlan _toPlan(RetirementPlanRow row) => RetirementPlan(
    referencePersonId: row.referencePersonId,
    retireAge: row.retireAge,
    lifeExpectancy: row.lifeExpectancy,
    desiredIncome: Money.fromCents(row.desiredIncomeCents),
    otherIncome: Money.fromCents(row.otherIncomeCents),
    monthlyContribution: Money.fromCents(row.monthlyContributionCents),
    realRateBp: row.realRateBp,
  );
}
