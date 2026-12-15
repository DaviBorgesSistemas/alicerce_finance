import '../shared/money.dart';
import 'net_worth_component.dart';

/// Uma fatia da composição dos ativos.
final class NetWorthPart {
  const NetWorthPart({
    required this.component,
    required this.amount,
    required this.share,
  });

  final NetWorthComponent component;
  final Money amount;

  /// Parte dos ativos (0,25 = 25%).
  final double share;
}
