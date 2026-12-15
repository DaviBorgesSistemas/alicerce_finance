import '../categorias/category.dart';
import '../shared/money.dart';
import 'budget_values.dart';

/// Resumo do plano num mês: renda e gastos médios (os KPIs da tela Plano),
/// os mesmos totais pelas metas, a economia ao cumprir as metas e a soma da
/// média e da meta por classificação.
///
/// Gastos incluem as classificações de investimento, como no protótipo: o
/// que vai para investimentos sai do orçamento do mês. A neutra fica fora.
final class PlanSummary {
  const PlanSummary({
    required this.averageIncome,
    required this.averageExpense,
    required this.goalIncome,
    required this.goalExpense,
    required this.goalSavings,
    required this.groups,
  });

  /// [categories] na ordem da tela (classificação, depois cadastro);
  /// [valuesByCategoryId] é o plano que vale no mês.
  factory PlanSummary.of(
    List<Category> categories,
    Map<String, BudgetValues> valuesByCategoryId,
  ) {
    var averageIncome = Money.zero;
    var averageExpense = Money.zero;
    var goalIncome = Money.zero;
    var goalExpense = Money.zero;
    var goalSavings = Money.zero;
    final totalsByGroupId = <String, BudgetValues>{};
    final groupsInOrder = <String, CategoryGroup>{};

    for (final category in categories) {
      final group = category.group;
      if (group.kind == CategoryGroupKind.neutral) continue;
      final values = valuesByCategoryId[category.id] ?? BudgetValues.zero;
      if (category.isArchived && values.isZero) continue;

      groupsInOrder.putIfAbsent(group.id, () => group);
      totalsByGroupId[group.id] =
          (totalsByGroupId[group.id] ?? BudgetValues.zero) + values;
      if (group.kind == CategoryGroupKind.income) {
        averageIncome += values.average;
        goalIncome += values.goal;
      } else {
        averageExpense += values.average;
        goalExpense += values.goal;
      }
      goalSavings += _savingsOf(values, group.kind);
    }

    return PlanSummary(
      averageIncome: averageIncome,
      averageExpense: averageExpense,
      goalIncome: goalIncome,
      goalExpense: goalExpense,
      goalSavings: goalSavings,
      groups: [
        for (final group in groupsInOrder.values)
          GroupBudget(group: group, values: totalsByGroupId[group.id]!),
      ],
    );
  }

  final Money averageIncome;

  /// Saídas e investimentos médios, positivo.
  final Money averageExpense;

  /// Soma das metas de renda.
  final Money goalIncome;

  /// Soma das metas de gastos e investimentos, positivo.
  final Money goalExpense;

  /// Quanto a família deixa de gastar por mês ao cumprir as metas (PLA-08):
  /// a soma de média − meta nas categorias de gasto com meta menor que a
  /// média. Investimento fica de fora: investir menos não é economia.
  final Money goalSavings;

  /// Classificações do plano (todas menos a neutra), na ordem da tela.
  final List<GroupBudget> groups;

  /// Quanto sobra por mês pelas médias (negativo se gastam mais do que
  /// ganham).
  Money get balance => averageIncome - averageExpense;

  /// [goalSavings] em 12 meses.
  Money get annualGoalSavings => goalSavings * 12;

  static Money _savingsOf(BudgetValues values, CategoryGroupKind kind) =>
      kind == CategoryGroupKind.expense && values.goal < values.average
      ? values.average - values.goal
      : Money.zero;
}

/// Média e meta somadas das categorias de uma classificação.
final class GroupBudget {
  const GroupBudget({required this.group, required this.values});

  final CategoryGroup group;
  final BudgetValues values;
}
