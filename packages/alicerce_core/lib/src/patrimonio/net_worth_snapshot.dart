import '../shared/money.dart';
import '../shared/month.dart';

/// A fotografia do patrimônio num mês: o total dos ativos e das dívidas na
/// última gravação do mês.
final class NetWorthSnapshot {
  const NetWorthSnapshot({
    required this.month,
    required this.assets,
    required this.debts,
  });

  final Month month;
  final Money assets;
  final Money debts;

  /// Patrimônio líquido: ativos menos dívidas (pode ser negativo).
  Money get net => assets - debts;

  @override
  bool operator ==(Object other) =>
      other is NetWorthSnapshot &&
      other.month == month &&
      other.assets == assets &&
      other.debts == debts;

  @override
  int get hashCode => Object.hash(month, assets, debts);
}
