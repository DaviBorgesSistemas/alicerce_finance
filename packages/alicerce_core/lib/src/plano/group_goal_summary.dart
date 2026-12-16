import '../categorias/category.dart';
import '../shared/money.dart';
import '../shared/search_text.dart';
import 'category_goal.dart';

/// Meta, gasto e quanto resta numa classificação, somando as categorias dela
/// (LAN-22, PLA-16).
///
/// ```dart
/// final summaries = summarizeGoalsByGroup(goals, groupOrder: groups);
/// summaries.first.balance; // meta − gasto; negativo = passou da meta
/// ```
final class GroupGoalSummary {
  const GroupGoalSummary({required this.group, required this.categories});

  final CategoryGroup group;

  /// As categorias da classificação com meta ou gasto, do maior gasto para o
  /// menor.
  final List<CategoryGoal> categories;

  Money get goal => Money.sum(categories.map((category) => category.goal));

  Money get spent => Money.sum(categories.map((category) => category.spent));

  /// Meta menos gasto: o quanto dá para gastar ainda ("seguindo metas"), ou,
  /// negativo, quanto já passou. O gasto de categoria sem meta também conta.
  Money get balance => goal - spent;

  GoalStatus get status {
    if (goal.isZero) return GoalStatus.noGoal;
    return spent > goal ? GoalStatus.overGoal : GoalStatus.withinGoal;
  }
}

/// Agrupa as metas por classificação, na ordem de [groupOrder]; classificação
/// sem nenhuma categoria com meta ou gasto não aparece.
List<GroupGoalSummary> summarizeGoalsByGroup(
  Iterable<CategoryGoal> goals, {
  required Iterable<CategoryGroup> groupOrder,
}) {
  final goalsByGroupId = <String, List<CategoryGoal>>{};
  for (final goal in goals) {
    goalsByGroupId.putIfAbsent(goal.category.group.id, () => []).add(goal);
  }
  return [
    for (final group in groupOrder)
      if (goalsByGroupId[group.id] case final inGroup?)
        GroupGoalSummary(
          group: group,
          categories: [...inGroup]..sort(_largerSpentFirst),
        ),
  ];
}

int _largerSpentFirst(CategoryGoal a, CategoryGoal b) {
  final bySpent = b.spent.compareTo(a.spent);
  if (bySpent != 0) return bySpent;
  return normalizeForSearch(
    a.category.name,
  ).compareTo(normalizeForSearch(b.category.name));
}
