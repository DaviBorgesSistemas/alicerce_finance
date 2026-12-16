import '../investimentos/investment.dart';
import '../investimentos/investment_balance.dart';
import '../investimentos/portfolio_evolution.dart';
import '../patrimonio/net_worth_snapshot.dart';
import '../shared/money.dart';
import '../shared/search_text.dart';

/// A posição da família no fim de um ano (31/12), comparada com o fim do
/// ano anterior: o patrimônio e cada investimento. É o que a declaração do
/// imposto de renda pede em "Bens e direitos" e "Dívidas".
///
/// - O patrimônio vem das fotografias mensais ([NetWorthSnapshot]): vale a
///   última do ano (dezembro, ou o último mês registrado no ano atual).
///   Bens e dívidas não têm histórico por item, só esse total.
/// - Cada investimento vale o último saldo registrado até 31/12. Ativo sem
///   saldo nenhum nas duas datas, ou com saldo zero nas duas, não aparece.
final class AnnualWealthReport {
  const AnnualWealthReport._({
    required this.year,
    required this.netWorth,
    required this.previousNetWorth,
    required this.investments,
  });

  /// [institutionNames] traduz o id da conta que guarda o ativo no nome da
  /// instituição.
  factory AnnualWealthReport.build({
    required int year,
    required Iterable<NetWorthSnapshot> snapshots,
    required Iterable<Investment> investments,
    required Iterable<InvestmentBalance> balanceHistory,
    required Map<String, String> institutionNames,
  }) {
    final pointsByInvestmentId = <String, List<InvestmentBalance>>{};
    for (final point in balanceHistory) {
      pointsByInvestmentId.putIfAbsent(point.investmentId, () => []).add(point);
    }
    for (final points in pointsByInvestmentId.values) {
      points.sort((a, b) => a.date.compareTo(b.date));
    }
    final endOfYear = DateTime(year, 12, 31);
    final endOfPreviousYear = DateTime(year - 1, 12, 31);

    final positions = <InvestmentYearEnd>[];
    for (final investment in investments) {
      final points = pointsByInvestmentId[investment.id] ?? const [];
      final balance = balanceOnOrBefore(points, endOfYear);
      final previousBalance = balanceOnOrBefore(points, endOfPreviousYear);
      final hasBalance = (balance ?? Money.zero).isPositive;
      final hadBalance = (previousBalance ?? Money.zero).isPositive;
      if (!hasBalance && !hadBalance) continue;
      positions.add(
        InvestmentYearEnd(
          investment: investment,
          institutionName: institutionNames[investment.accountId] ?? '',
          balance: balance ?? Money.zero,
          previousBalance: previousBalance ?? Money.zero,
        ),
      );
    }
    positions.sort(_byBalanceThenProduct);

    return AnnualWealthReport._(
      year: year,
      netWorth: _lastSnapshotOf(year, snapshots),
      previousNetWorth: _lastSnapshotOf(year - 1, snapshots),
      investments: positions,
    );
  }

  final int year;

  /// O patrimônio no fim do ano; `null` se nenhuma fotografia foi gravada
  /// no ano.
  final NetWorthSnapshot? netWorth;

  /// O patrimônio no fim do ano anterior; `null` se não há fotografia dele.
  final NetWorthSnapshot? previousNetWorth;

  /// Do maior saldo para o menor.
  final List<InvestmentYearEnd> investments;

  Money get investmentsBalance =>
      Money.sum(investments.map((position) => position.balance));

  Money get previousInvestmentsBalance =>
      Money.sum(investments.map((position) => position.previousBalance));

  /// Nada a mostrar: sem fotografia do patrimônio e sem investimentos.
  bool get isEmpty => netWorth == null && investments.isEmpty;

  static NetWorthSnapshot? _lastSnapshotOf(
    int year,
    Iterable<NetWorthSnapshot> snapshots,
  ) {
    NetWorthSnapshot? last;
    for (final snapshot in snapshots) {
      if (snapshot.month.year != year) continue;
      if (last == null || snapshot.month.isAfter(last.month)) last = snapshot;
    }
    return last;
  }

  static int _byBalanceThenProduct(InvestmentYearEnd a, InvestmentYearEnd b) {
    final byBalance = b.balance.compareTo(a.balance);
    if (byBalance != 0) return byBalance;
    return normalizeForSearch(
      a.investment.product,
    ).compareTo(normalizeForSearch(b.investment.product));
  }
}

/// O saldo de um investimento em 31/12 e em 31/12 do ano anterior.
final class InvestmentYearEnd {
  const InvestmentYearEnd({
    required this.investment,
    required this.institutionName,
    required this.balance,
    required this.previousBalance,
  });

  final Investment investment;

  /// O banco ou a corretora; vazio se a conta não foi encontrada.
  final String institutionName;

  /// Saldo em 31/12 do ano do relatório (zero se ainda não havia).
  final Money balance;

  /// Saldo em 31/12 do ano anterior (zero se ainda não havia).
  final Money previousBalance;

  Money get change => balance - previousBalance;
}
