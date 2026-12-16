import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../categorias/categories_provider.dart';
import 'plano_controller.dart';

/// Todas as versões do plano, atualizadas a cada gravação.
final budgetHistoryProvider = StreamProvider<BudgetHistory>(
  (ref) =>
      ref.watch(budgetRepositoryProvider).watchEntries().map(BudgetHistory.new),
);

/// Todas as versões do plano por subcategoria (PLA-14, ADR 0013), pelo id
/// da subcategoria.
final subcategoryBudgetHistoryProvider = StreamProvider<BudgetHistory>(
  (ref) => ref
      .watch(subcategoryBudgetRepositoryProvider)
      .watchEntries()
      .map(BudgetHistory.ofSubcategories),
);

/// De que mês a que mês somar os gastos.
typedef SpendingPeriod = ({Month from, Month to});

/// Saído por categoria num período, atualizado a cada gravação.
final spendingProvider =
    StreamProvider.family<Map<String, Money>, SpendingPeriod>(
      (ref, period) => ref
          .watch(budgetRepositoryProvider)
          .watchSpending(from: period.from, to: period.to),
    );

/// Saído por subcategoria num período, atualizado a cada gravação.
final subcategorySpendingProvider =
    StreamProvider.family<Map<String, Money>, SpendingPeriod>(
      (ref, period) => ref
          .watch(subcategoryBudgetRepositoryProvider)
          .watchSpending(from: period.from, to: period.to),
    );

/// O plano que vale hoje: KPIs e médias por classificação. É o que se edita
/// (ADR 0012).
final currentPlanProvider = Provider<AsyncValue<CurrentPlan>>((ref) {
  final currentMonth = ref.watch(
    planoControllerProvider.select((view) => view.currentMonth),
  );
  final history = ref.watch(budgetHistoryProvider);
  final categories = ref.watch(categoriesProvider);
  final subcategories = ref.watch(subcategoriesProvider);
  final subcategoryHistory = ref.watch(subcategoryBudgetHistoryProvider);
  return whenAllLoaded(
    [history, categories, subcategories, subcategoryHistory],
    () {
      final values = history.requireValue.allValuesIn(currentMonth);
      return CurrentPlan(
        categories: categories.requireValue,
        valuesByCategoryId: values,
        summary: PlanSummary.of(categories.requireValue, values),
        categoryIdsBudgetedBySubcategory: categoryIdsBudgetedBySubcategory(
          subcategories: subcategories.requireValue,
          subcategoryHistory: subcategoryHistory.requireValue,
          month: currentMonth,
        ),
      );
    },
  );
});

/// Quantos meses de custos essenciais a reserva deve cobrir.
final emergencyMonthsProvider = StreamProvider<int>(
  (ref) => ref.watch(householdRepositoryProvider).watchEmergencyMonths(),
);

/// A reserva de emergência ideal pelo plano de hoje (PLA-05).
final emergencyReserveProvider = Provider<AsyncValue<EmergencyReserve>>((ref) {
  final plan = ref.watch(currentPlanProvider);
  final months = ref.watch(emergencyMonthsProvider);
  return whenAllLoaded(
    [plan, months],
    () => EmergencyReserve.of(
      plan.requireValue.summary,
      months: months.requireValue,
    ),
  );
});

/// As metas do mês (ou ano) exibido, na ordem escolhida.
final categoryGoalsProvider = Provider<AsyncValue<List<CategoryGoal>>>((ref) {
  final view = ref.watch(planoControllerProvider);
  final months = view.period.monthsAround(view.month);
  final history = ref.watch(budgetHistoryProvider);
  final categories = ref.watch(categoriesProvider);
  final spending = ref.watch(
    spendingProvider((from: months.first, to: months.last)),
  );
  return whenAllLoaded(
    [history, categories, spending],
    () => buildCategoryGoals(
      categories: categories.requireValue,
      history: history.requireValue,
      spending: spending.requireValue,
      month: view.month,
      period: view.period,
      sort: view.sort,
    ),
  );
});

/// As metas do mês (ou ano) exibido na tela Plano, somadas por
/// classificação (PLA-16).
final goalGroupSummariesProvider = Provider<AsyncValue<List<GroupGoalSummary>>>(
  (ref) {
    final goals = ref.watch(categoryGoalsProvider);
    final categories = ref.watch(categoriesProvider);
    return whenAllLoaded(
      [goals, categories],
      () => summarizeGoalsByGroup(
        goals.requireValue,
        groupOrder: _groupsInOrderOfAppearance(categories.requireValue),
      ),
    );
  },
);

/// As metas de [month] somadas por classificação, para a tela Lançamentos
/// (LAN-22). Mês passado usa o plano que valia nele (ADR 0012).
final monthGoalGroupSummariesProvider =
    Provider.family<AsyncValue<List<GroupGoalSummary>>, Month>((ref, month) {
      final history = ref.watch(budgetHistoryProvider);
      final categories = ref.watch(categoriesProvider);
      final spending = ref.watch(spendingProvider((from: month, to: month)));
      return whenAllLoaded([history, categories, spending], () {
        final goals = buildCategoryGoals(
          categories: categories.requireValue,
          history: history.requireValue,
          spending: spending.requireValue,
          month: month,
          period: PlanPeriod.monthly,
          sort: GoalSort.spent,
        );
        return summarizeGoalsByGroup(
          goals,
          groupOrder: _groupsInOrderOfAppearance(categories.requireValue),
        );
      });
    });

List<CategoryGroup> _groupsInOrderOfAppearance(List<Category> categories) => [
  ...{
    for (final category in categories) category.group.id: category.group,
  }.values,
];

/// O plano de hoje com o que as telas precisam para editá-lo.
final class CurrentPlan {
  const CurrentPlan({
    required this.categories,
    required this.valuesByCategoryId,
    required this.summary,
    this.categoryIdsBudgetedBySubcategory = const {},
  });

  final List<Category> categories;
  final Map<String, BudgetValues> valuesByCategoryId;
  final PlanSummary summary;

  /// Categorias cuja média e meta são a soma das subcategorias (PLA-14):
  /// só se mudam pelas subcategorias.
  final Set<String> categoryIdsBudgetedBySubcategory;

  bool isBudgetedBySubcategory(String categoryId) =>
      categoryIdsBudgetedBySubcategory.contains(categoryId);

  BudgetValues valuesOf(String categoryId) =>
      valuesByCategoryId[categoryId] ?? BudgetValues.zero;

  /// Categorias da classificação que podem entrar no plano: as ativas e as
  /// arquivadas que ainda têm valores.
  List<Category> categoriesOf(CategoryGroup group) => [
    for (final category in categories)
      if (category.group.id == group.id &&
          (!category.isArchived || !valuesOf(category.id).isZero))
        category,
  ];
}
