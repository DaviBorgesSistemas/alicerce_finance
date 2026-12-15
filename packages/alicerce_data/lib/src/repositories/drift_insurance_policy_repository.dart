import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [InsurancePolicyRepository] sobre a tabela `insurance_policies`.
final class DriftInsurancePolicyRepository
    implements InsurancePolicyRepository {
  DriftInsurancePolicyRepository({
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
         table: database.insurancePolicies,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<InsurancePolicies, InsurancePolicyRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<InsurancePolicy>> watchAll() {
    final query = _database.select(_database.insurancePolicies)
      ..where((_) => _rows.isVisible())
      ..orderBy([(policy) => OrderingTerm(expression: policy.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toPolicy(row)],
    );
  }

  @override
  Future<String> create(InsurancePolicyDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _checkInsuredPersonExists(draft.insuredPersonId);
      final id = _ids.newId();
      await _writer.insert(
        _database.insurancePolicies,
        _editableColumns(draft).copyWith(
          id: Value(id),
          householdId: Value(_householdId),
          // Os instantes são preenchidos pelo SyncedWriter.
          createdAt: const Value(''),
          updatedAt: const Value(''),
        ),
      );
      return id;
    });
  }

  @override
  Future<void> update(String id, InsurancePolicyDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _checkInsuredPersonExists(draft.insuredPersonId);
      await _writer.update(
        _database.insurancePolicies,
        id,
        _editableColumns(draft),
      );
    });
  }

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  Future<void> _checkInsuredPersonExists(String? personId) async {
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

  static InsurancePoliciesCompanion _editableColumns(
    InsurancePolicyDraft draft,
  ) => InsurancePoliciesCompanion(
    personId: Value(draft.insuredPersonId),
    insurer: Value(draft.insurer),
    type: Value(draft.type.code),
    coverageCents: Value(draft.coverage.cents),
    premiumCents: Value(draft.premium.cents),
    renewalDate: Value(
      draft.renewalDate == null ? null : toStoredDate(draft.renewalDate!),
    ),
  );

  static void _checkIsValid(InsurancePolicyDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static InsurancePolicy _toPolicy(InsurancePolicyRow row) => InsurancePolicy(
    id: row.id,
    insurer: row.insurer,
    type: InsuranceType.fromCode(row.type),
    coverage: Money.fromCents(row.coverageCents),
    premium: Money.fromCents(row.premiumCents),
    insuredPersonId: row.personId,
    renewalDate: switch (row.renewalDate) {
      final date? => parseStoredDate(date),
      null => null,
    },
  );
}
