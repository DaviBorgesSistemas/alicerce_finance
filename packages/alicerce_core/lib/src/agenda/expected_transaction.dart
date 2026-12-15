import '../lancamentos/payment_means.dart';
import '../lancamentos/transaction.dart';
import '../lancamentos/transaction_draft.dart';
import '../shared/money.dart';

/// Lançamento "previsto": uma recorrência dos meses anteriores que ainda não
/// apareceu no mês. Não está gravado; vira lançamento quando a família
/// clica em "Lançar".
final class ExpectedTransaction {
  const ExpectedTransaction({
    required this.date,
    required this.amount,
    required this.basedOn,
  });

  /// Mesmo dia do mês da última ocorrência (no último dia, em meses curtos).
  final DateTime date;

  /// Média das duas últimas ocorrências, com o sinal (saída negativa).
  final Money amount;

  /// A ocorrência do mês anterior, de onde vêm categoria, conta e textos.
  final Transaction basedOn;

  /// Identifica o previsto na tela; é o id da ocorrência que o originou.
  String get id => basedOn.id;

  String get title => basedOn.title;
  PaymentMeans get means => basedOn.means;
  String? get categoryId => basedOn.categoryId;
  bool get isIncome => amount.isPositive;

  /// O rascunho do lançamento, para o painel "Novo lançamento" ou para
  /// "Lançar todos". As observações não vêm: costumam ser do mês passado.
  TransactionDraft toDraft() => TransactionDraft(
    direction: isIncome
        ? TransactionDirection.income
        : TransactionDirection.expense,
    amount: amount.abs(),
    date: date,
    means: basedOn.means,
    categoryId: basedOn.categoryId,
    subcategoryId: basedOn.subcategoryId,
    merchant: basedOn.merchant,
    description: basedOn.description,
    paymentMethod: basedOn.paymentMethod,
    personId: basedOn.personId,
    tags: basedOn.tags,
  );
}
