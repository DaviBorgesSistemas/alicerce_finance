import '../categorias/category.dart';
import '../shared/money.dart';
import 'transaction.dart';

/// Entradas e saídas de um conjunto de lançamentos (em geral, de um mês).
///
/// Lançamentos neutros (pagamento de fatura, transferência entre contas,
/// resgate) não são renda nem gasto e ficam fora. Sem categoria, conta pelo
/// sinal do valor.
final class MonthSummary {
  const MonthSummary({required this.income, required this.expense});

  factory MonthSummary.of(
    Iterable<Transaction> transactions,
    Map<String, Category> categoriesById,
  ) {
    var income = Money.zero;
    var expense = Money.zero;
    for (final transaction in transactions) {
      if (_isNeutral(transaction, categoriesById)) continue;
      if (transaction.isIncome) {
        income += transaction.amount;
      } else {
        expense -= transaction.amount;
      }
    }
    return MonthSummary(income: income, expense: expense);
  }

  static const empty = MonthSummary(income: Money.zero, expense: Money.zero);

  final Money income;

  /// Total das saídas, positivo.
  final Money expense;

  /// Quanto sobrou (negativo se gastou mais do que entrou).
  Money get net => income - expense;

  static bool _isNeutral(
    Transaction transaction,
    Map<String, Category> categoriesById,
  ) =>
      transaction.isTransfer ||
      (categoriesById[transaction.categoryId]?.isNeutral ?? false);
}
