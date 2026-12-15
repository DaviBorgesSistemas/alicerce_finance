import '../shared/money.dart';

/// Média e meta de uma categoria no plano, sempre por mês e nunca
/// negativas.
///
/// A **média** é quanto a família costuma gastar (ou receber); a **meta** é
/// quanto quer gastar. Meta menor que a média é economia pretendida.
final class BudgetValues {
  const BudgetValues({required this.average, required this.goal});

  static const zero = BudgetValues(average: Money.zero, goal: Money.zero);

  final Money average;
  final Money goal;

  /// Média e meta zeradas: a categoria está fora do plano.
  bool get isZero => average.isZero && goal.isZero;

  BudgetValues operator +(BudgetValues other) =>
      BudgetValues(average: average + other.average, goal: goal + other.goal);

  @override
  bool operator ==(Object other) =>
      other is BudgetValues && other.average == average && other.goal == goal;

  @override
  int get hashCode => Object.hash(average, goal);

  @override
  String toString() => 'BudgetValues(média $average, meta $goal)';
}
