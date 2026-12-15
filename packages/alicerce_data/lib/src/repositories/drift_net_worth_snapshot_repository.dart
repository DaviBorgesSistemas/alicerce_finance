import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';

/// [NetWorthSnapshotRepository] sobre a tabela `net_worth_snapshots`.
final class DriftNetWorthSnapshotRepository
    implements NetWorthSnapshotRepository {
  DriftNetWorthSnapshotRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids;

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;

  @override
  Stream<List<NetWorthSnapshot>> watchAll() {
    final snapshots = _database.netWorthSnapshots;
    final query = _database.select(snapshots)
      ..where(
        (snapshot) =>
            snapshot.householdId.equals(_householdId) &
            snapshot.deletedAt.isNull(),
      )
      ..orderBy([(snapshot) => OrderingTerm(expression: snapshot.month)]);
    return query.watch().map(
      (rows) => [for (final row in rows) _toSnapshot(row)],
    );
  }

  @override
  Future<void> record(NetWorthSnapshot snapshot) =>
      _database.transaction(() async {
        final snapshots = _database.netWorthSnapshots;
        final month = snapshot.month.toString();
        final current =
            await (_database.select(snapshots)..where(
                  (row) =>
                      row.householdId.equals(_householdId) &
                      row.month.equals(month) &
                      row.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (current == null) {
          await _writer.insert(
            snapshots,
            NetWorthSnapshotsCompanion(
              id: Value(_ids.newId()),
              householdId: Value(_householdId),
              month: Value(month),
              assetsCents: Value(snapshot.assets.cents),
              debtsCents: Value(snapshot.debts.cents),
              // Os instantes são preenchidos pelo SyncedWriter.
              createdAt: const Value(''),
              updatedAt: const Value(''),
            ),
          );
          return;
        }
        if (_toSnapshot(current) == snapshot) return;
        await _writer.update(
          snapshots,
          current.id,
          NetWorthSnapshotsCompanion(
            assetsCents: Value(snapshot.assets.cents),
            debtsCents: Value(snapshot.debts.cents),
          ),
        );
      });

  static NetWorthSnapshot _toSnapshot(NetWorthSnapshotRow row) =>
      NetWorthSnapshot(
        month: Month.parse(row.month),
        assets: Money.fromCents(row.assetsCents),
        debts: Money.fromCents(row.debtsCents),
      );
}
