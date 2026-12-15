import '../shared/month.dart';
import 'net_worth_snapshot.dart';

/// As fotografias dos últimos [months] meses até [through], do mais antigo
/// ao mais novo. Mês sem fotografia fica de fora: o app só mostra o que a
/// família de fato registrou.
///
/// ```dart
/// netWorthEvolution(snapshots, through: Month(2026, 12), months: 12);
/// ```
List<NetWorthSnapshot> netWorthEvolution(
  Iterable<NetWorthSnapshot> snapshots, {
  required Month through,
  required int months,
}) {
  final first = through.plus(1 - months);
  return [
    for (final snapshot in snapshots)
      if (!snapshot.month.isBefore(first) && !snapshot.month.isAfter(through))
        snapshot,
  ]..sort((a, b) => a.month.compareTo(b.month));
}
