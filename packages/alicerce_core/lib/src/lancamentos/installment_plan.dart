import '../contas/statement_cycle.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import 'payment_means.dart';
import 'transaction_draft.dart';

/// Um lançamento a gravar, saído de um rascunho: a compra à vista vira um;
/// a parcelada, um por parcela.
final class PlannedTransaction {
  const PlannedTransaction({
    required this.date,
    required this.amount,
    this.statementMonth,
    this.installmentNumber,
    this.installmentTotal,
  });

  final DateTime date;

  /// Com sinal (saída negativa).
  final Money amount;
  final Month? statementMonth;

  /// `null` nos dois = à vista.
  final int? installmentNumber;
  final int? installmentTotal;
}

/// Os lançamentos que o [draft] válido cria.
///
/// Compra parcelada em N vezes: o total é dividido em N parcelas que somam
/// exatamente o total (os centavos que sobram vão para as primeiras); a
/// parcela 1 fica na data da compra, e cada uma das seguintes um mês depois,
/// no mesmo dia (ou no último dia, em meses mais curtos). A parcela 1 entra
/// na fatura da compra, e cada seguinte na fatura do mês seguinte.
///
/// [billingDays] é obrigatório quando o lançamento é num cartão.
List<PlannedTransaction> planTransactions(
  TransactionDraft draft, {
  BillingDays? billingDays,
}) {
  if (!draft.isValid) throw ArgumentError('Rascunho do lançamento inválido');
  final purchaseDate = draft.date!;
  final firstStatement = switch (draft.means!) {
    CardMeans() =>
      draft.statementMonth ??
          _requireBillingDays(billingDays).statementMonthOf(purchaseDate),
    AccountMeans() => null,
  };

  final total = draft.installmentCount;
  if (total == 1) {
    return [
      PlannedTransaction(
        date: purchaseDate,
        amount: draft.signedAmount,
        statementMonth: firstStatement,
      ),
    ];
  }

  final amounts = draft.signedAmount.splitInto(total);
  final purchaseMonth = Month.of(purchaseDate);
  return [
    for (var index = 0; index < total; index++)
      PlannedTransaction(
        date: purchaseMonth.plus(index).dayClampedToMonth(purchaseDate.day),
        amount: amounts[index],
        statementMonth: firstStatement?.plus(index),
        installmentNumber: index + 1,
        installmentTotal: total,
      ),
  ];
}

BillingDays _requireBillingDays(BillingDays? billingDays) {
  if (billingDays == null) {
    throw ArgumentError('Lançamento de cartão precisa dos dias da fatura');
  }
  return billingDays;
}
