import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'household_rows.dart';

/// [CreditCardRepository] sobre a tabela `cards`.
final class DriftCreditCardRepository implements CreditCardRepository {
  DriftCreditCardRepository({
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
         table: database.cards,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final HouseholdRows<Cards, CardRow> _rows;

  /// Os ids são UUID v7, em ordem de criação: ordenar por id é ordenar pela
  /// ordem do cadastro.
  @override
  Stream<List<CreditCard>> watchAll() {
    final query = _database.select(_database.cards)
      ..where((_) => _rows.isVisible())
      ..orderBy([(card) => OrderingTerm(expression: card.id)]);
    return query.watch().map((rows) => [for (final row in rows) _toCard(row)]);
  }

  @override
  Future<String> create(CreditCardDraft draft) async {
    _checkIsValid(draft);
    final id = _ids.newId();
    await _writer.insert(
      _database.cards,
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
  Future<void> update(String id, CreditCardDraft draft) {
    _checkIsValid(draft);
    return _database.transaction(() async {
      await _rows.findVisible(id);
      await _writer.update(_database.cards, id, _editableColumns(draft));
    });
  }

  @override
  Future<void> delete(String id) => _rows.softDelete(id);

  @override
  Future<void> restore(String id) => _rows.restore(id);

  static CardsCompanion _editableColumns(CreditCardDraft draft) {
    final billingDays = draft.billingDays;
    return CardsCompanion(
      name: Value(draft.name),
      last4: Value(draft.lastFourDigits),
      limitCents: Value(draft.limit.cents),
      closingDay: Value(billingDays.closingDay),
      dueDay: Value(billingDays.dueDay),
      color: Value(draft.colorHex),
      ownerPersonId: Value(draft.ownerPersonId),
      paymentAccountId: Value(draft.paymentAccountId),
      variant: Value(draft.variant?.code),
    );
  }

  static void _checkIsValid(CreditCardDraft draft) {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
  }

  static CreditCard _toCard(CardRow row) => CreditCard(
    id: row.id,
    name: row.name,
    lastFourDigits: row.last4,
    limit: Money.fromCents(row.limitCents),
    billingDays: BillingDays(closingDay: row.closingDay, dueDay: row.dueDay),
    colorHex: row.color,
    ownerPersonId: row.ownerPersonId,
    paymentAccountId: row.paymentAccountId,
    variant: CreditCardVariant.fromCode(row.variant),
  );
}
