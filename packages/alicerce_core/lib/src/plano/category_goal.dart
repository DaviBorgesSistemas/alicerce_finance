import '../categorias/category.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'budget_history.dart';
import 'plan_period.dart';

/// Uma linha das metas da tela Plano: média, meta e quanto foi gasto na
/// categoria no período (mês ou ano).
final class CategoryGoal {
  const CategoryGoal({
    required this.category,
    required this.average,
    required this.goal,
    required this.spent,
  });

  final Category category;

  /// Média no período (no ano, a soma das médias de cada mês).
  final Money average;

  /// Meta no período (no ano, a soma das metas de cada mês).
  final Money goal;

  /// Saído no período, nunca negativo (estornos maiores que os gastos
  /// contam como zero).
  final Money spent;

  GoalStatus get status {
    if (goal.isZero) return GoalStatus.noGoal;
    return spent > goal ? GoalStatus.overGoal : GoalStatus.withinGoal;
  }

  /// Quanto ainda dá para gastar sem passar da meta; zero se já passou.
  Money get remaining => spent > goal ? Money.zero : goal - spent;

  /// Quanto passou da meta; zero se não passou.
  Money get excess => spent > goal ? spent - goal : Money.zero;

  /// A média aparece riscada quando a meta é menor que ela (PLA-11).
  bool get isAverageStruck => goal.isPositive && goal < average;
}

enum GoalStatus { noGoal, withinGoal, overGoal }

/// Ordem das metas na tela (PLA-12).
enum GoalSort { average, goal, spent, name }

/// Monta as linhas de metas do período que contém [month]: as categorias de
/// gasto e de investimento que têm média ou meta, ou que tiveram gasto.
///
/// [spending] é o saído por categoria no período (ver
/// `BudgetRepository.watchSpending`).
List<CategoryGoal> buildCategoryGoals({
  required List<Category> categories,
  required BudgetHistory history,
  required Map<String, Money> spending,
  required Month month,
  required PlanPeriod period,
  required GoalSort sort,
}) {
  final months = period.monthsAround(month);
  final goals = <CategoryGoal>[];
  for (final category in categories) {
    if (!_isSpendingGroup(category.group)) continue;
    final values = history.sumOver(category.id, months);
    final spent = spending[category.id] ?? Money.zero;
    if (values.isZero && !spent.isPositive) continue;
    goals.add(
      CategoryGoal(
        category: category,
        average: values.average,
        goal: values.goal,
        spent: spent.isNegative ? Money.zero : spent,
      ),
    );
  }
  return goals..sort(_comparatorFor(sort));
}

/// As metas de gasto mais perto de estourar (ou já estouradas), para o
/// resumo da tela Início: só categorias de gasto com meta e com gasto no
/// período, da maior fração gasto ÷ meta para a menor, até [limit].
List<CategoryGoal> mostAdvancedGoals(
  Iterable<CategoryGoal> goals, {
  int limit = 5,
}) {
  final started = [
    for (final goal in goals)
      if (goal.category.group.kind == CategoryGroupKind.expense &&
          goal.goal.isPositive &&
          goal.spent.isPositive)
        goal,
  ];
  // Compara spent/goal sem divisão: a.spent × b.goal contra b.spent × a.goal.
  started.sort(
    (a, b) =>
        (b.spent.cents * a.goal.cents).compareTo(a.spent.cents * b.goal.cents),
  );
  return started.take(limit).toList();
}

bool _isSpendingGroup(CategoryGroup group) =>
    group.kind == CategoryGroupKind.expense ||
    group.kind == CategoryGroupKind.investment;

/// Valores do maior para o menor; empate e nome em ordem alfabética, sem
/// diferenciar acentos.
int Function(CategoryGoal, CategoryGoal) _comparatorFor(GoalSort sort) =>
    (a, b) {
      final byValue = switch (sort) {
        GoalSort.average => b.average.compareTo(a.average),
        GoalSort.goal => b.goal.compareTo(a.goal),
        GoalSort.spent => b.spent.compareTo(a.spent),
        GoalSort.name => 0,
      };
      if (byValue != 0) return byValue;
      return normalizeForSearch(
        a.category.name,
      ).compareTo(normalizeForSearch(b.category.name));
    };
