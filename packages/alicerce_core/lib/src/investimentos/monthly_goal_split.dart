import '../shared/money.dart';
import 'investment_goal.dart';

/// Como a meta de investimento mensal se divide entre os objetivos da
/// carteira (INV-07). O que não foi dividido fica "sem destino".
///
/// ```dart
/// final split = MonthlyGoalSplit(
///   total: Money.fromCents(150000),
///   shares: {InvestmentGoal.emergencyReserve: Money.fromCents(50000)},
/// );
/// split.unassigned; // R$ 1.000,00
/// ```
final class MonthlyGoalSplit {
  const MonthlyGoalSplit({required this.total, required this.shares});

  /// Os objetivos que podem receber parte da meta: todos menos "Não alocado".
  static final List<InvestmentGoal> goals = [
    for (final goal in InvestmentGoal.values)
      if (goal != InvestmentGoal.unallocated) goal,
  ];

  /// A meta de investimento mensal da família.
  final Money total;

  /// O que cada objetivo recebe; objetivo ausente não recebe nada.
  final Map<InvestmentGoal, Money> shares;

  Money shareOf(InvestmentGoal goal) => shares[goal] ?? Money.zero;

  Money get assigned => Money.sum(shares.values);

  /// Quanto da meta ainda não tem objetivo; negativo quando a divisão passa
  /// da meta (a meta foi reduzida depois de dividir).
  Money get unassigned => total - assigned;

  bool get isOverAssigned => unassigned.isNegative;

  /// Nada foi dividido ainda.
  bool get isEmpty => !assigned.isPositive;

  /// A mensagem para mostrar à família se esta divisão não pode ser gravada,
  /// ou `null` se está certa.
  String? get problem {
    if (shares.keys.contains(InvestmentGoal.unallocated)) {
      return 'A meta só pode ser dividida entre objetivos da carteira.';
    }
    if (shares.values.any((share) => share.isNegative)) {
      return 'O valor de um objetivo não pode ser negativo.';
    }
    if (isOverAssigned) {
      return 'A soma dos objetivos passa da meta mensal. Reduza algum valor ou '
          'aumente a meta.';
    }
    return null;
  }
}
