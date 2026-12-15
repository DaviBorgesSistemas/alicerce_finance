import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [ProtectionNeedRepository] sobre a tabela `protection_needs`: uma linha
/// por titular, criada na primeira vez que a família configura a cobertura
/// dele.
final class DriftProtectionNeedRepository implements ProtectionNeedRepository {
  DriftProtectionNeedRepository({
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
         table: database.protectionNeeds,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<ProtectionNeeds, ProtectionNeedRow> _rows;

  @override
  Stream<List<ProtectionNeed>> watchAll() {
    final query = _database.select(_database.protectionNeeds)
      ..where((_) => _rows.isVisible());
    return query.watch().map((rows) => [for (final row in rows) _toNeed(row)]);
  }

  @override
  Future<void> save(ProtectionNeed need) {
    final problems = need.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
    return _database.transaction(() async {
      await _checkPersonExists(need.personId);
      final existing =
          await (_database.select(_database.protectionNeeds)..where(
                (row) => _rows.isVisible() & row.personId.equals(need.personId),
              ))
              .getSingleOrNull();
      if (existing == null) {
        await _insert(need);
      } else {
        await _writer.update(
          _database.protectionNeeds,
          existing.id,
          _editableColumns(need),
        );
      }
    });
  }

  Future<void> _insert(ProtectionNeed need) => _writer.insert(
    _database.protectionNeeds,
    _editableColumns(need).copyWith(
      id: Value(_ids.newId()),
      householdId: Value(_householdId),
      personId: Value(need.personId),
      // Os instantes são preenchidos pelo SyncedWriter.
      createdAt: const Value(''),
      updatedAt: const Value(''),
    ),
  );

  Future<void> _checkPersonExists(String personId) async {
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

  static ProtectionNeedsCompanion _editableColumns(ProtectionNeed need) =>
      ProtectionNeedsCompanion(
        educationCents: Value(need.education.cents),
        lifestyleMonthlyCents: Value(need.lifestyleMonthly.cents),
        lifestyleYears: Value(need.lifestyleYears),
        successionCents: Value(need.succession.cents),
      );

  static ProtectionNeed _toNeed(ProtectionNeedRow row) => ProtectionNeed(
    personId: row.personId,
    education: Money.fromCents(row.educationCents),
    lifestyleMonthly: Money.fromCents(row.lifestyleMonthlyCents),
    lifestyleYears: row.lifestyleYears,
    succession: Money.fromCents(row.successionCents),
  );
}
