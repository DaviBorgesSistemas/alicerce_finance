import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../categorias/categories_provider.dart';
import '../contas/contas_providers.dart';
import '../futuro/futuro_providers.dart';
import '../futuro/retirement_providers.dart';
import '../investimentos/investimentos_providers.dart';
import '../lancamentos/lancamentos_providers.dart';
import '../patrimonio/patrimonio_providers.dart';
import '../plano/plano_providers.dart';

/// O mês de hoje, que é o que a tela Início resume.
final homeMonthProvider = Provider<Month>(
  (ref) => Month.of(ref.watch(clockProvider)()),
);

/// A nota de saúde financeira pelo plano de hoje, pelos lançamentos sem
/// categoria do mês, pelo patrimônio, pela reserva de emergência e pelos
/// projetos de curto prazo.
final financialHealthProvider = Provider<AsyncValue<FinancialHealth>>((ref) {
  final plan = ref.watch(currentPlanProvider);
  final transactions = ref.watch(
    monthTransactionsProvider(ref.watch(homeMonthProvider)),
  );
  final netWorth = ref.watch(netWorthProvider);
  final emergencyReserve = ref.watch(emergencyReserveProgressProvider);
  final shortTermProjects = ref.watch(shortTermProjectSummaryProvider);
  final retirement = ref.watch(savedRetirementProjectionProvider);
  final projects = ref.watch(projectsProvider);
  final today = ref.watch(clockProvider)();
  return whenAllLoaded(
    [
      plan,
      transactions,
      netWorth,
      emergencyReserve,
      shortTermProjects,
      retirement,
      if (!projects.hasError) projects,
    ],
    () {
      final uncategorized = transactions.requireValue.where(
        (transaction) => transaction.isUncategorized,
      );
      return FinancialHealth.assess(
        plan: plan.requireValue.summary,
        uncategorizedThisMonth: uncategorized.length,
        netWorth: netWorth.requireValue,
        emergencyReserve: emergencyReserve.requireValue,
        shortTermProjects: shortTermProjects.requireValue,
        retirement: retirement.requireValue,
        // Se os projetos não carregarem, a nota vale sem a mensagem SAU-10.
        projectsVersusSavings: projects.value == null
            ? null
            : ProjectsVersusSavings.of(
                projects: projects.requireValue,
                today: today,
                monthlySavings: plan.requireValue.summary.balance,
              ),
      );
    },
  );
});

/// Entradas e saídas do mês de hoje e do anterior, para comparar.
typedef HomeMonthSummaries = ({MonthSummary current, MonthSummary previous});

final homeMonthSummariesProvider = Provider<AsyncValue<HomeMonthSummaries>>((
  ref,
) {
  final month = ref.watch(homeMonthProvider);
  final current = ref.watch(monthTransactionsProvider(month));
  final previous = ref.watch(monthTransactionsProvider(month.previous));
  final categories = ref.watch(categoriesProvider);
  return whenAllLoaded([current, previous, categories], () {
    final categoriesById = {
      for (final category in categories.requireValue) category.id: category,
    };
    return (
      current: MonthSummary.of(current.requireValue, categoriesById),
      previous: MonthSummary.of(previous.requireValue, categoriesById),
    );
  });
});

/// Soma dos saldos informados nas contas.
final accountsBalanceProvider = Provider<AsyncValue<Money>>(
  (ref) => ref
      .watch(accountsProvider)
      .whenData(
        (accounts) => Money.sum(accounts.map((account) => account.balance)),
      ),
);

/// Os últimos lançamentos de qualquer mês, atualizados a cada gravação.
final recentTransactionsProvider = StreamProvider<List<Transaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchRecent(),
);

/// Todas as metas de gasto e investimento do mês de hoje, com o gasto até
/// agora.
final homeMonthGoalsProvider = Provider<AsyncValue<List<CategoryGoal>>>((ref) {
  final month = ref.watch(homeMonthProvider);
  final history = ref.watch(budgetHistoryProvider);
  final categories = ref.watch(categoriesProvider);
  final spending = ref.watch(spendingProvider((from: month, to: month)));
  return whenAllLoaded(
    [history, categories, spending],
    () => buildCategoryGoals(
      categories: categories.requireValue,
      history: history.requireValue,
      spending: spending.requireValue,
      month: month,
      period: PlanPeriod.monthly,
      sort: GoalSort.spent,
    ),
  );
});

/// As metas do mês mais perto de estourar.
final homeGoalsProvider = Provider<AsyncValue<List<CategoryGoal>>>(
  (ref) => ref.watch(homeMonthGoalsProvider).whenData(mostAdvancedGoals),
);
