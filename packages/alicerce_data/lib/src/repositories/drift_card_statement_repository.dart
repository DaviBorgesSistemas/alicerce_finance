import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../sync/synced_writer.dart';
import 'transaction_columns.dart';
import 'transaction_references.dart';

/// [CardStatementRepository] sobre a tabela `transactions`: a fatura é o
/// conjunto de lançamentos do cartão com o mesmo `statement_month`.
final class DriftCardStatementRepository implements CardStatementRepository {
  DriftCardStatementRepository({
    required AppDatabase database,
    required SyncedWriter writer,
    required String householdId,
    IdGenerator ids = const UuidV7Generator(),
  }) : _database = database,
       _writer = writer,
       _householdId = householdId,
       _ids = ids,
       _references = TransactionReferences(
         database: database,
         householdId: householdId,
       );

  final AppDatabase _database;
  final SyncedWriter _writer;
  final String _householdId;
  final IdGenerator _ids;
  final TransactionReferences _references;

  /// Compras (e estornos) são os lançamentos sem `transfer_id`; os
  /// pagamentos são os créditos com `transfer_id` (ligados a uma saída da
  /// conta ou vindos do extrato do cartão). Usa o índice
  /// `transactions_card_statement_idx`.
  @override
  Stream<List<StatementTotals>> watchTotals() {
    final query = _database.customSelect(
      'SELECT card_id, statement_month, '
      '  COALESCE(SUM(CASE WHEN transfer_id IS NULL '
      '    THEN -amount_cents END), 0) AS charged_cents, '
      '  COALESCE(SUM(CASE WHEN transfer_id IS NOT NULL '
      '    THEN amount_cents END), 0) AS paid_cents '
      'FROM transactions '
      'WHERE household_id = ?1 AND deleted_at IS NULL '
      '  AND card_id IS NOT NULL AND statement_month IS NOT NULL '
      'GROUP BY card_id, statement_month',
      variables: [Variable(_householdId)],
      readsFrom: {_database.transactions},
    );
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          StatementTotals(
            cardId: row.read<String>('card_id'),
            month: Month.parse(row.read<String>('statement_month')),
            charged: Money.fromCents(row.read<int>('charged_cents')),
            paid: Money.fromCents(row.read<int>('paid_cents')),
          ),
      ],
    );
  }

  @override
  Stream<List<Transaction>> watchStatement(String cardId, Month month) {
    final transactions = _database.transactions;
    final query = _database.select(transactions)
      ..where(
        (row) =>
            row.householdId.equals(_householdId) &
            row.deletedAt.isNull() &
            row.cardId.equals(cardId) &
            row.statementMonth.equals(month.toString()),
      )
      ..orderBy([
        (row) => OrderingTerm(expression: row.date),
        (row) => OrderingTerm(expression: row.id),
      ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          toTransaction(
            row,
            joinedTags: null,
            isStatementPayment: row.transferId != null,
          ),
      ],
    );
  }

  @override
  Future<String> pay(StatementPaymentDraft draft) async {
    final problems = draft.problems();
    if (problems.isNotEmpty) throw ArgumentError(problems.values.join(' '));
    return _database.transaction(() async {
      await _references.billingDaysOf(CardMeans(draft.cardId));
      await _references.checkAccountExists(draft.accountId!);
      final cardName = await _cardName(draft.cardId);
      final categoryId = await _references.statementPaymentCategoryId();
      final paymentId = _ids.newId();
      final amount = draft.amount!;
      final shared = TransactionsCompanion(
        date: Value(toStoredDate(draft.date!)),
        description: Value('Pagamento da fatura $cardName'),
        categoryId: Value(categoryId),
        transferId: Value(paymentId),
        paymentMethod: Value(paymentMethodCode(PaymentMethod.transfer)),
      );
      await _insert(
        shared.copyWith(
          accountId: Value(draft.accountId),
          amountCents: Value(-amount.cents),
        ),
      );
      await _insert(
        shared.copyWith(
          cardId: Value(draft.cardId),
          statementMonth: Value(draft.statementMonth.toString()),
          amountCents: Value(amount.cents),
        ),
      );
      return paymentId;
    });
  }

  Future<void> _insert(TransactionsCompanion side) => _writer.insert(
    _database.transactions,
    side.copyWith(
      id: Value(_ids.newId()),
      householdId: Value(_householdId),
      // Os instantes são preenchidos pelo SyncedWriter.
      createdAt: const Value(''),
      updatedAt: const Value(''),
    ),
  );

  Future<String> _cardName(String cardId) async {
    final cards = _database.cards;
    final card = await (_database.select(
      cards,
    )..where((row) => row.id.equals(cardId))).getSingle();
    return card.name;
  }
}
