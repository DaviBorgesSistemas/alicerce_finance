import '../shared/money.dart';

/// Uma fatia da carteira: quanto do dinheiro está numa categoria, classe ou
/// objetivo.
final class PortfolioSlice {
  const PortfolioSlice({
    required this.label,
    required this.balance,
    required this.share,
  });

  final String label;
  final Money balance;

  /// Parte da carteira, de 0 a 1.
  final double share;
}
