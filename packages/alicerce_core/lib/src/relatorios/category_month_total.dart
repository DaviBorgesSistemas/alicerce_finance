import '../shared/money.dart';
import '../shared/month.dart';

/// O que entrou e o que saiu numa categoria num mês, somado no banco.
/// Transferências entre contas e pagamentos de fatura não entram.
///
/// Entradas e saídas vêm separadas, lançamento a lançamento, para que o
/// fluxo de caixa conte como as telas do mês (sem categoria, pelo sinal) e
/// a tendência desconte os estornos da categoria.
final class CategoryMonthTotal {
  const CategoryMonthTotal({
    required this.month,
    required this.categoryId,
    required this.income,
    required this.expense,
  });

  final Month month;

  /// `null` = lançamentos sem categoria.
  final String? categoryId;

  /// Soma dos lançamentos positivos.
  final Money income;

  /// Soma dos lançamentos negativos, positiva.
  final Money expense;
}
