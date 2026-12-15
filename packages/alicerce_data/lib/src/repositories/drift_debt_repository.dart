import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [DebtRepository] sobre a tabela `debts`.
final class DriftDebtRepository implements DebtRepository {
  DriftDebtRepository({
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
         table: database.debts,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<Debts, DebtRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<Debt>> watchAll() {
    final query = _database.select(_database.debts)
      ..where((_) => _rows.isVisible())
      ..orderBy([(debt) => OrderingTerm(expression: debt.id)]);
    return query.watch().map((rows) => [for (final row in rows) _toDebt(row)]);
  }

  @override
  Future<String> create(DebtDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _writer.insert(
      _database.debts,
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
  Future<void> update(String id, DebtDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _writer.update(_database.debts, id, _editableColumns(draft));
    });
  }

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  static DebtsCompanion _editableColumns(DebtDraft draft) => DebtsCompanion(
    type: Value(draft.type.code),
    name: Value(draft.name),
    institution: Value(draft.institution),
    balanceCents: Value(draft.balance.cents),
    installmentCents: Value(draft.installment.cents),
    remainingInstallments: Value(draft.remainingInstallments),
    dueDay: Value(draft.dueDay),
  );

  static void _checkIsValid(DebtDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static Debt _toDebt(DebtRow row) => Debt(
    id: row.id,
    type: DebtType.fromCode(row.type),
    name: row.name,
    institution: row.institution,
    balance: Money.fromCents(row.balanceCents),
    installment: Money.fromCents(row.installmentCents),
    remainingInstallments: row.remainingInstallments,
    dueDay: row.dueDay,
  );
}
