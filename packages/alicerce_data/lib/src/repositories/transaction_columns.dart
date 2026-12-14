import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Conversão entre a linha de `transactions` e o [Transaction] do core.

/// Separador das tags juntadas pelo SQL (`group_concat`): um caractere que
/// ninguém digita.
const tagSeparator = '\u001f';

Transaction toTransaction(TransactionRow row, {required String? joinedTags}) =>
    Transaction(
      id: row.id,
      date: parseStoredDate(row.date),
      amount: Money.fromCents(row.amountCents),
      means: _meansOf(row),
      statementMonth: switch (row.statementMonth) {
        final month? => Month.parse(month),
        null => null,
      },
      categoryId: row.categoryId,
      subcategoryId: row.subcategoryId,
      merchant: row.merchant,
      description: row.description,
      notes: row.notes,
      paymentMethod: switch (row.paymentMethod) {
        final code? => _paymentMethodOf(code),
        null => null,
      },
      personId: row.personId,
      tags: TransactionDraft.normalizeTags(
        joinedTags?.split(tagSeparator) ?? const [],
      ),
      installment: _installmentOf(row),
      transferId: row.transferId,
    );

/// As colunas que o formulário de lançamento altera. Data, valor e fatura
/// vêm à parte: numa compra parcelada, mudam de uma parcela para outra.
TransactionsCompanion editableColumns(TransactionDraft draft) {
  final means = draft.means!;
  return TransactionsCompanion(
    categoryId: Value(draft.categoryId),
    subcategoryId: Value(draft.subcategoryId),
    merchant: Value(draft.merchant),
    description: Value(draft.description),
    notes: Value(draft.notes),
    accountId: Value(means is AccountMeans ? means.accountId : null),
    cardId: Value(means is CardMeans ? means.cardId : null),
    paymentMethod: Value(switch (draft.paymentMethod) {
      final method? => paymentMethodCode(method),
      null => null,
    }),
    personId: Value(draft.personId),
  );
}

/// Códigos da coluna `transactions.payment_method` (`docs/banco/schema.sql`).
String paymentMethodCode(PaymentMethod method) => switch (method) {
  PaymentMethod.pix => 'pix',
  PaymentMethod.debit => 'debito',
  PaymentMethod.credit => 'credito',
  PaymentMethod.boleto => 'boleto',
  PaymentMethod.cash => 'dinheiro',
  PaymentMethod.transfer => 'transferencia',
  PaymentMethod.other => 'outro',
};

PaymentMethod _paymentMethodOf(String code) => switch (code) {
  'pix' => PaymentMethod.pix,
  'debito' => PaymentMethod.debit,
  'credito' => PaymentMethod.credit,
  'boleto' => PaymentMethod.boleto,
  'dinheiro' => PaymentMethod.cash,
  'transferencia' => PaymentMethod.transfer,
  _ => PaymentMethod.other,
};

/// O banco garante exatamente um dos dois (conta ou cartão).
PaymentMeans _meansOf(TransactionRow row) => switch (row.cardId) {
  final cardId? => CardMeans(cardId),
  null => AccountMeans(row.accountId!),
};

Installment? _installmentOf(TransactionRow row) {
  final (seriesId, number, total) = (
    row.seriesId,
    row.installmentNumber,
    row.installmentTotal,
  );
  if (seriesId == null || number == null || total == null) return null;
  return Installment(seriesId: seriesId, number: number, total: total);
}
