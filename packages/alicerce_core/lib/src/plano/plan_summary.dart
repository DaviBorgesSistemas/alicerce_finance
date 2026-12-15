import '../categorias/category.dart';
import '../shared/money.dart';
import 'budget_values.dart';

/// Resumo do plano num mês: renda e gastos médios (os KPIs da tela Plano) e
/// a soma da média e da meta por classificação.
///
/// Gastos incluem as classificações de investimento, como no protótipo: o
/// que vai para investimentos sai do orçamento do mês. A neutra fica fora.
final class PlanSummary {
  const PlanSummary({
    required this.averageIncome,
    required this.averageExpense,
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
      } else {
        averageExpense += values.average;
      }
    }

    return PlanSummary(
      averageIncome: averageIncome,
      averageExpense: averageExpense,
      groups: [
        for (final group in groupsInOrder.values)
          GroupBudget(group: group, values: totalsByGroupId[group.id]!),
      ],
    );
  }

  final Money averageIncome;

  /// Saídas e investimentos médios, positivo.
  final Money averageExpense;

  /// Classificações do plano (todas menos a neutra), na ordem da tela.
  final List<GroupBudget> groups;

  /// Quanto sobra por mês pelas médias (negativo se gastam mais do que
  /// ganham).
  Money get balance => averageIncome - averageExpense;
}

/// Média e meta somadas das categorias de uma classificação.
final class GroupBudget {
  const GroupBudget({required this.group, required this.values});

  final CategoryGroup group;
  final BudgetValues values;
}
