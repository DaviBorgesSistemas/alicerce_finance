import '../categorias/category.dart';
import '../shared/money.dart';
import 'plan_summary.dart';

/// Qual valor do plano o gráfico mostra: as médias ("Atual") ou as metas
/// ("Com metas").
enum PlanBasis { average, goal }

/// Dados do gráfico renda × gastos da tela Plano (PLA-02): uma barra com a
/// renda e outra com os gastos empilhados por classificação.
///
/// ```dart
/// final bars = IncomeExpenseBars.of(summary, PlanBasis.goal);
/// bars.income;   // soma das metas de renda
/// bars.segments; // classificações de gasto com valor, na ordem da tela
/// ```
final class IncomeExpenseBars {
  const IncomeExpenseBars({required this.income, required this.segments});

  factory IncomeExpenseBars.of(PlanSummary summary, PlanBasis basis) {
    final income = switch (basis) {
      PlanBasis.average => summary.averageIncome,
      PlanBasis.goal => summary.goalIncome,
    };
    return IncomeExpenseBars(
      income: income,
      segments: [
        for (final groupBudget in summary.groups)
          if (groupBudget.group.kind != CategoryGroupKind.income)
            if (_amountOf(groupBudget, basis) case final amount
                when amount.isPositive)
              ExpenseSegment(group: groupBudget.group, amount: amount),
      ],
    );
  }

  final Money income;

  /// Classificações de gasto e de investimento com valor, de baixo para
  /// cima na barra (ordem da tela).
  final List<ExpenseSegment> segments;

  /// Altura da barra de gastos.
  Money get expense => Money.sum(segments.map((segment) => segment.amount));

  /// Nada no plano: sem renda e sem gastos.
  bool get isEmpty => income.isZero && segments.isEmpty;

  /// Fração dos gastos que [segment] representa, de 0 a 1.
  double shareOf(ExpenseSegment segment) =>
      expense.isZero ? 0 : segment.amount.cents / expense.cents;

  static Money _amountOf(GroupBudget groupBudget, PlanBasis basis) =>
      switch (basis) {
        PlanBasis.average => groupBudget.values.average,
        PlanBasis.goal => groupBudget.values.goal,
      };
}

/// Um bloco da barra de gastos: uma classificação e o valor dela.
final class ExpenseSegment {
  const ExpenseSegment({required this.group, required this.amount});

  final CategoryGroup group;
  final Money amount;
}
