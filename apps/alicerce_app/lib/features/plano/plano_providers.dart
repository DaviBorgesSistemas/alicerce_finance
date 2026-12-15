import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../categorias/categories_provider.dart';
import 'plano_controller.dart';

/// Todas as versões do plano, atualizadas a cada gravação.
final budgetHistoryProvider = StreamProvider<BudgetHistory>(
  (ref) =>
      ref.watch(budgetRepositoryProvider).watchEntries().map(BudgetHistory.new),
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

/// O plano que vale hoje: KPIs e médias por classificação. É o que se edita
/// (ADR 0012).
final currentPlanProvider = Provider<AsyncValue<CurrentPlan>>((ref) {
  final currentMonth = ref.watch(
    planoControllerProvider.select((view) => view.currentMonth),
  );
  final history = ref.watch(budgetHistoryProvider);
  final categories = ref.watch(categoriesProvider);
  return _whenAllLoaded([history, categories], () {
    final values = history.requireValue.allValuesIn(currentMonth);
    return CurrentPlan(
      categories: categories.requireValue,
      valuesByCategoryId: values,
      summary: PlanSummary.of(categories.requireValue, values),
    );
  });
});

/// Quantos meses de custos essenciais a reserva deve cobrir.
final emergencyMonthsProvider = StreamProvider<int>(
  (ref) => ref.watch(householdRepositoryProvider).watchEmergencyMonths(),
);

/// A reserva de emergência ideal pelo plano de hoje (PLA-05).
final emergencyReserveProvider = Provider<AsyncValue<EmergencyReserve>>((ref) {
  final plan = ref.watch(currentPlanProvider);
  final months = ref.watch(emergencyMonthsProvider);
  return _whenAllLoaded(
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
  return _whenAllLoaded(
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

/// O plano de hoje com o que as telas precisam para editá-lo.
final class CurrentPlan {
  const CurrentPlan({
    required this.categories,
    required this.valuesByCategoryId,
    required this.summary,
  });

  final List<Category> categories;
  final Map<String, BudgetValues> valuesByCategoryId;
  final PlanSummary summary;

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

/// Erro em qualquer fonte vira erro; alguma ainda sem dado, carregando;
/// todas prontas, o resultado de [build].
///
/// O erro é lido por `hasError`, e não por `AsyncError`: enquanto o
/// Riverpod tenta de novo sozinho, a fonte fica "carregando com erro".
AsyncValue<R> _whenAllLoaded<R>(
  List<AsyncValue<Object>> sources,
  R Function() build,
) {
  for (final source in sources) {
    if (source.hasError) {
      return AsyncValue.error(source.error!, source.stackTrace!);
    }
  }
  if (sources.any((source) => !source.hasValue)) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data(build());
}
