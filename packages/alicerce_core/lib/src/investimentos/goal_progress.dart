import '../shared/money.dart';

/// Quanto já foi alcançado de uma meta (reserva de emergência, aporte do
/// mês...). Meta zero = ainda sem meta.
final class GoalProgress {
  const GoalProgress({required this.current, required this.target});

  final Money current;
  final Money target;

  bool get hasTarget => target.isPositive;

  bool get isReached => hasTarget && current >= target;

  /// Parte da meta já alcançada (1 = 100%, pode passar disso); `null` sem
  /// meta.
  double? get ratio => hasTarget ? current.cents / target.cents : null;
}
