import '../shared/money.dart';
import 'investment.dart';
import 'investment_goal.dart';
import 'portfolio_slice.dart';

/// A carteira de investimentos da família: o total e as divisões por
/// categoria, classe e objetivo (INV-01, INV-03, INV-09).
final class InvestmentPortfolio {
  InvestmentPortfolio(Iterable<Investment> investments)
    : investments = List.unmodifiable(investments);

  /// As fatias de uma rosca nunca passam disto (uma cor para cada); o resto
  /// vira "Outros".
  static const maxSlices = 7;

  static const otherSlicesLabel = 'Outros';

  final List<Investment> investments;

  bool get isEmpty => investments.isEmpty;

  Money get total => Money.sum(investments.map((item) => item.balance));

  /// Quanto está alocado no [goal].
  Money allocatedTo(InvestmentGoal goal) => Money.sum(
    investments.where((item) => item.goal == goal).map((item) => item.balance),
  );

  /// Dinheiro ainda sem objetivo.
  Money get unallocated => allocatedTo(InvestmentGoal.unallocated);

  /// Os ativos do maior para o menor saldo (nome desempata).
  List<Investment> get byBalance => [...investments]..sort(_largerBalanceFirst);

  List<PortfolioSlice> byCategory() => _slices((item) => item.category.label);

  List<PortfolioSlice> byAssetClass() =>
      _slices((item) => item.assetClass.label);

  List<PortfolioSlice> byGoal() => _slices((item) => item.goal.label);

  /// Soma os saldos pelo rótulo, do maior para o menor, sem fatias zeradas.
  /// Passando de [maxSlices], as menores se juntam em "Outros".
  List<PortfolioSlice> _slices(String Function(Investment) labelOf) {
    final balances = <String, Money>{};
    for (final item in investments) {
      balances.update(
        labelOf(item),
        (sum) => sum + item.balance,
        ifAbsent: () => item.balance,
      );
    }
    final sorted = [
      for (final entry in balances.entries)
        if (entry.value.isPositive) (label: entry.key, balance: entry.value),
    ]..sort(_largerSliceFirst);

    final kept = sorted.length <= maxSlices
        ? sorted
        : [
            ...sorted.take(maxSlices - 1),
            (
              label: otherSlicesLabel,
              balance: Money.sum(
                sorted.skip(maxSlices - 1).map((s) => s.balance),
              ),
            ),
          ];
    final totalCents = total.cents;
    return [
      for (final slice in kept)
        PortfolioSlice(
          label: slice.label,
          balance: slice.balance,
          share: slice.balance.cents / totalCents,
        ),
    ];
  }

  static int _largerBalanceFirst(Investment a, Investment b) {
    final byBalance = b.balance.compareTo(a.balance);
    return byBalance != 0 ? byBalance : a.product.compareTo(b.product);
  }

  static int _largerSliceFirst(
    ({String label, Money balance}) a,
    ({String label, Money balance}) b,
  ) {
    final byBalance = b.balance.compareTo(a.balance);
    return byBalance != 0 ? byBalance : a.label.compareTo(b.label);
  }
}
