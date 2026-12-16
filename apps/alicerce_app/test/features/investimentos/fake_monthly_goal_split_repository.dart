import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

/// Divisão da meta mensal em memória; confere a soma contra a meta dada, como
/// o repositório de verdade.
final class FakeMonthlyGoalSplitRepository
    implements MonthlyGoalSplitRepository {
  FakeMonthlyGoalSplitRepository({
    this.monthlyGoal = Money.zero,
    Map<InvestmentGoal, Money> initial = const {},
  }) : _shares = {...initial};

  final Money monthlyGoal;
  Map<InvestmentGoal, Money> _shares;
  final _changes = StreamController<void>.broadcast();

  /// Faz a próxima gravação falhar (estado de erro do painel).
  bool shouldFailOnSave = false;

  Map<InvestmentGoal, Money> get shares => Map.unmodifiable(_shares);

  @override
  Stream<Map<InvestmentGoal, Money>> watchShares() async* {
    yield shares;
    await for (final _ in _changes.stream) {
      yield shares;
    }
  }

  @override
  Future<void> saveShares(Map<InvestmentGoal, Money> shares) async {
    if (shouldFailOnSave) throw StateError('disco indisponível');
    final problem = MonthlyGoalSplit(
      total: monthlyGoal,
      shares: shares,
    ).problem;
    if (problem != null) throw ArgumentError(problem);
    _shares = {
      for (final entry in shares.entries)
        if (entry.value.isPositive) entry.key: entry.value,
    };
    _changes.add(null);
  }
}
