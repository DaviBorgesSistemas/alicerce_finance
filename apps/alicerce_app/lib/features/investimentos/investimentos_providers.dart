import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../categorias/categories_provider.dart';
import '../plano/plano_providers.dart';

/// Quantos meses a evolução da carteira mostra, contando o atual.
const portfolioEvolutionMonths = 12;

/// Ativos da carteira, atualizados a cada gravação.
final investmentsProvider = StreamProvider<List<Investment>>(
  (ref) => ref.watch(investmentRepositoryProvider).watchAll(),
);

/// Histórico de saldos de todos os ativos, atualizado a cada gravação.
final investmentBalanceHistoryProvider =
    StreamProvider<List<InvestmentBalance>>(
      (ref) => ref.watch(investmentRepositoryProvider).watchBalanceHistory(),
    );

/// A carteira: total e divisões por categoria, classe e objetivo.
final portfolioProvider = Provider<AsyncValue<InvestmentPortfolio>>(
  (ref) => ref.watch(investmentsProvider).whenData(InvestmentPortfolio.new),
);

/// O que cada objetivo recebe da meta mensal (INV-07), atualizado a cada
/// gravação.
final monthlyGoalSharesProvider = StreamProvider<Map<InvestmentGoal, Money>>(
  (ref) => ref.watch(monthlyGoalSplitRepositoryProvider).watchShares(),
);

/// Quanto a família quer investir por mês (zero = sem meta).
final monthlyInvestmentGoalProvider = StreamProvider<Money>(
  (ref) => ref.watch(householdRepositoryProvider).watchMonthlyInvestmentGoal(),
);

/// A meta mensal dividida entre os objetivos (INV-07). Se a divisão não
/// carregar, a tela segue sem ela: a meta mensal e a carteira continuam.
final monthlyGoalSplitProvider = Provider<AsyncValue<MonthlyGoalSplit>>((ref) {
  final goal = ref.watch(monthlyInvestmentGoalProvider);
  final shares = ref.watch(monthlyGoalSharesProvider);
  return whenAllLoaded(
    [goal, if (!shares.hasError) shares],
    () => MonthlyGoalSplit(
      total: goal.requireValue,
      shares: shares.value ?? const {},
    ),
  );
});

/// Quanto foi investido no mês de hoje: os lançamentos das categorias da
/// classificação Investimentos (INV-02).
final investedThisMonthProvider = Provider<AsyncValue<Money>>((ref) {
  final month = Month.of(ref.watch(clockProvider)());
  final spending = ref.watch(spendingProvider((from: month, to: month)));
  final categories = ref.watch(categoriesProvider);
  return whenAllLoaded([spending, categories], () {
    final investmentCategoryIds = {
      for (final category in categories.requireValue)
        if (category.group.kind == CategoryGroupKind.investment) category.id,
    };
    return Money.sum([
      for (final entry in spending.requireValue.entries)
        if (investmentCategoryIds.contains(entry.key)) entry.value,
    ]);
  });
});

/// Progresso da meta de investimento do mês.
final monthlyInvestmentProgressProvider = Provider<AsyncValue<GoalProgress>>((
  ref,
) {
  final invested = ref.watch(investedThisMonthProvider);
  final goal = ref.watch(monthlyInvestmentGoalProvider);
  return whenAllLoaded(
    [invested, goal],
    () =>
        GoalProgress(current: invested.requireValue, target: goal.requireValue),
  );
});

/// O total da carteira no fim de cada um dos últimos meses.
final portfolioEvolutionProvider =
    Provider<AsyncValue<List<MonthlyPortfolioTotal>>>((ref) {
      final through = Month.of(ref.watch(clockProvider)());
      return ref
          .watch(investmentBalanceHistoryProvider)
          .whenData(
            (history) => portfolioEvolution(
              history,
              through: through,
              months: portfolioEvolutionMonths,
            ),
          );
    });

/// Progresso da reserva de emergência: o alocado nela contra a reserva ideal
/// do plano (INV-04). Se o plano não pôde ser calculado, a meta fica zerada
/// e o cartão mostra só o valor alocado.
final emergencyReserveProgressProvider = Provider<AsyncValue<GoalProgress>>((
  ref,
) {
  final portfolio = ref.watch(portfolioProvider);
  final reserve = ref.watch(emergencyReserveProvider);
  return whenAllLoaded(
    [portfolio, if (!reserve.hasError) reserve],
    () => GoalProgress(
      current: portfolio.requireValue.allocatedTo(
        InvestmentGoal.emergencyReserve,
      ),
      target: reserve.value?.target ?? Money.zero,
    ),
  );
});

/// Projetos de vida (tela Futuro), atualizados a cada gravação.
final goalProjectsProvider = StreamProvider<List<Project>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

/// Os projetos que contam, totalizados por prazo: curto, médio e longo
/// (INV-05). O valor necessário de cada prazo é a meta do objetivo da
/// carteira de mesmo nome.
final goalProjectSummariesProvider =
    Provider<AsyncValue<List<ProjectHorizonSummary>>>((ref) {
      final today = ref.watch(clockProvider)();
      return ref
          .watch(goalProjectsProvider)
          .whenData((projects) => summarizeProjectsByHorizon(projects, today));
    });

/// O total dos projetos de curto prazo (até 2 anos), que entra na nota de
/// saúde financeira (SAU-09).
final shortTermProjectSummaryProvider =
    Provider<AsyncValue<ProjectHorizonSummary>>(
      (ref) => ref
          .watch(goalProjectSummariesProvider)
          .whenData(
            (summaries) => summaries.firstWhere(
              (summary) => summary.horizon == ProjectHorizon.shortTerm,
            ),
          ),
    );
