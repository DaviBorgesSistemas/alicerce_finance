import '../shared/money.dart';
import '../shared/month.dart';
import 'payment_means.dart';
import 'payment_method.dart';
import 'transaction_draft.dart';

/// Lançamento: uma entrada ou saída de dinheiro numa conta ou num cartão.
final class Transaction {
  const Transaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.means,
    this.statementMonth,
    this.categoryId,
    this.subcategoryId,
    this.merchant = '',
    this.description = '',
    this.notes,
    this.paymentMethod,
    this.personId,
    this.tags = const [],
    this.installment,
    this.transferId,
    this.isStatementPayment = false,
  });

  final String id;

  /// Dia do lançamento, sem hora.
  final DateTime date;

  /// Negativo = saída, positivo = entrada. Nunca zero.
  final Money amount;
  final PaymentMeans means;

  /// Fatura em que a compra entra; só em lançamentos de cartão (ADR 0010).
  final Month? statementMonth;

  /// `null` = sem categoria (aparece no aviso "sem categoria").
  final String? categoryId;
  final String? subcategoryId;

  /// Onde foi: "Supermercado Boa Compra".
  final String merchant;

  /// O que foi: "Compra do mês".
  final String description;
  final String? notes;
  final PaymentMethod? paymentMethod;

  /// Titular a quem o lançamento se refere (ex.: de quem é a renda).
  final String? personId;

  /// Tags livres ("Férias", "13º"), em ordem alfabética.
  final List<String> tags;

  /// Parcela de uma compra parcelada; `null` = à vista.
  final Installment? installment;

  /// Liga os dois lados de uma transferência entre contas.
  final String? transferId;

  /// Um dos dois lados de um pagamento de fatura (a saída na conta ou o
  /// crédito no cartão). Também é um lançamento neutro ([isTransfer]), mas
  /// não se edita como transferência entre contas.
  final bool isStatementPayment;

  bool get isIncome => amount.isPositive;
  bool get isTransfer => transferId != null;
  bool get isUncategorized => categoryId == null;

  /// Texto principal da linha: o estabelecimento ou, sem ele, a descrição.
  String get title => merchant.isNotEmpty ? merchant : description;

  /// Os dados editáveis, para abrir o formulário de edição (ou duplicar).
  /// Uma parcela é editada sozinha, como lançamento à vista.
  TransactionDraft toDraft() => TransactionDraft(
    direction: isIncome
        ? TransactionDirection.income
        : TransactionDirection.expense,
    amount: amount.abs(),
    date: date,
    means: means,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    merchant: merchant,
    description: description,
    notes: notes ?? '',
    paymentMethod: paymentMethod,
    personId: personId,
    tags: tags,
  );
}

/// Parcela [number] de [total] de uma compra; as parcelas da mesma compra
/// têm o mesmo [seriesId].
final class Installment {
  const Installment({
    required this.seriesId,
    required this.number,
    required this.total,
  });

  final String seriesId;
  final int number;
  final int total;

  /// "2/10".
  String get label => '$number/$total';
}
