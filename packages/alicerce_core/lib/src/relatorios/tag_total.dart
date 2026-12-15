import '../shared/money.dart';

/// Quanto entrou e saiu nos lançamentos com uma tag num período ("Férias",
/// "Reembolso"). Transferências e pagamentos de fatura não entram.
final class TagTotal {
  const TagTotal({
    required this.name,
    required this.income,
    required this.expense,
    required this.transactionCount,
  });

  final String name;

  /// Soma dos lançamentos positivos.
  final Money income;

  /// Soma dos lançamentos negativos, positiva.
  final Money expense;

  final int transactionCount;
}
