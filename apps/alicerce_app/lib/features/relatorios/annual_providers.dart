import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../categorias/categories_provider.dart';
import '../contas/contas_providers.dart';
import '../familia/people_provider.dart';
import '../investimentos/investimentos_providers.dart';
import '../patrimonio/patrimonio_providers.dart';
import 'relatorios_controller.dart';

/// O ano de hoje.
final currentYearProvider = Provider<int>(
  (ref) => ref.watch(clockProvider)().year,
);

/// Os anos que a aba anual oferece: os que têm lançamentos e o de hoje, do
/// mais antigo ao mais novo.
final reportYearsProvider = Provider<AsyncValue<List<int>>>((ref) {
  final currentYear = ref.watch(currentYearProvider);
  return ref
      .watch(yearsWithTransactionsProvider)
      .whenData((years) => ({...years, currentYear}.toList()..sort()));
});

final yearsWithTransactionsProvider = StreamProvider<List<int>>(
  (ref) => ref.watch(reportRepositoryProvider).watchYearsWithTransactions(),
);

/// O ano escolhido; sem escolha (ou com um ano que sumiu da lista), o de
/// hoje.
final selectedReportYearProvider = Provider<int>((ref) {
  final currentYear = ref.watch(currentYearProvider);
  final chosen = ref.watch(
    relatoriosControllerProvider.select((view) => view.year),
  );
  final years = ref.watch(reportYearsProvider).value;
  if (chosen == null || years == null || !years.contains(chosen)) {
    return currentYear;
  }
  return chosen;
});

/// Entradas e saídas por mês e categoria no ano escolhido.
final annualCategoryTotalsProvider = StreamProvider<List<CategoryMonthTotal>>((
  ref,
) {
  final year = ref.watch(selectedReportYearProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchCategoryTotals(from: Month(year, 1), to: Month(year, 12));
});

/// A renda por mês e titular no ano escolhido.
final annualPersonIncomesProvider = StreamProvider<List<PersonMonthIncome>>((
  ref,
) {
  final year = ref.watch(selectedReportYearProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchIncomeByPerson(from: Month(year, 1), to: Month(year, 12));
});

/// O resumo do ano escolhido.
final annualReportProvider = Provider<AsyncValue<AnnualReport>>((ref) {
  final year = ref.watch(selectedReportYearProvider);
  final currentMonth = Month.of(ref.watch(clockProvider)());
  final totals = ref.watch(annualCategoryTotalsProvider);
  final incomes = ref.watch(annualPersonIncomesProvider);
  final categories = ref.watch(categoriesProvider);
  final people = ref.watch(peopleProvider);
  return whenAllLoaded(
    [totals, incomes, categories, people],
    () => AnnualReport.build(
      year: year,
      currentMonth: currentMonth,
      totals: totals.requireValue,
      categoriesById: {
        for (final category in categories.requireValue) category.id: category,
      },
      incomeByPerson: incomes.requireValue,
      holders: people.requireValue,
    ),
  );
});

/// O patrimônio e os investimentos no fim do ano escolhido.
final annualWealthProvider = Provider<AsyncValue<AnnualWealthReport>>((ref) {
  final year = ref.watch(selectedReportYearProvider);
  final snapshots = ref.watch(netWorthSnapshotsProvider);
  final investments = ref.watch(investmentsProvider);
  final history = ref.watch(investmentBalanceHistoryProvider);
  final accounts = ref.watch(accountsProvider);
  return whenAllLoaded(
    [snapshots, investments, history, accounts],
    () => AnnualWealthReport.build(
      year: year,
      snapshots: snapshots.requireValue,
      investments: investments.requireValue,
      balanceHistory: history.requireValue,
      institutionNames: {
        for (final account in accounts.requireValue)
          account.id: account.institution,
      },
    ),
  );
});

/// Exportar só faz sentido com tudo carregado e algum lançamento no ano.
final canExportAnnualProvider = Provider<bool>((ref) {
  final report = ref.watch(annualReportProvider).value;
  return report != null &&
      !report.isEmpty &&
      ref.watch(annualWealthProvider).hasValue;
});

/// "Tentar de novo" depois de um erro na aba anual.
void retryAnnualReport(WidgetRef ref) => ref
  ..invalidate(annualCategoryTotalsProvider)
  ..invalidate(annualPersonIncomesProvider)
  ..invalidate(yearsWithTransactionsProvider)
  ..invalidate(categoriesProvider);
