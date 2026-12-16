import '../shared/money.dart';
import '../shared/month.dart';
import 'investment_balance.dart';

/// O total da carteira no fim de um mês.
final class MonthlyPortfolioTotal {
  const MonthlyPortfolioTotal({required this.month, required this.total});

  final Month month;
  final Money total;
}

/// Evolução da carteira: o total no fim de cada mês, a partir do histórico
/// de saldos.
///
/// Em cada mês, cada ativo vale o último saldo registrado até o último dia
/// dele; ativo ainda sem registro não conta. Os meses anteriores ao primeiro
/// registro ficam de fora.
///
/// ```dart
/// portfolioEvolution(history, through: Month(2026, 12), months: 12);
/// ```
List<MonthlyPortfolioTotal> portfolioEvolution(
  Iterable<InvestmentBalance> history, {
  required Month through,
  int months = 12,
}) {
  final pointsByInvestment = <String, List<InvestmentBalance>>{};
  for (final point in history) {
    pointsByInvestment.putIfAbsent(point.investmentId, () => []).add(point);
  }
  for (final points in pointsByInvestment.values) {
    points.sort((a, b) => a.date.compareTo(b.date));
  }
  final firstDate = history.isEmpty
      ? null
      : history.map((point) => point.date).reduce(_earlier);
  if (firstDate == null) return const [];

  final firstMonth = Month.of(firstDate);
  final evolution = <MonthlyPortfolioTotal>[];
  for (var offset = months - 1; offset >= 0; offset--) {
    final month = through.plus(-offset);
    if (month.isBefore(firstMonth)) continue;
    evolution.add(
      MonthlyPortfolioTotal(
        month: month,
        total: Money.sum([
          for (final points in pointsByInvestment.values)
            balanceOnOrBefore(points, month.lastDay) ?? Money.zero,
        ]),
      ),
    );
  }
  return evolution;
}

DateTime _earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

/// O último saldo até [day] (inclusive) de um ativo, dado o histórico dele
/// em [sortedPoints] (do dia mais antigo ao mais novo); `null` se ainda não
/// havia.
Money? balanceOnOrBefore(List<InvestmentBalance> sortedPoints, DateTime day) {
  Money? latest;
  for (final point in sortedPoints) {
    if (point.date.isAfter(day)) break;
    latest = point.balance;
  }
  return latest;
}
