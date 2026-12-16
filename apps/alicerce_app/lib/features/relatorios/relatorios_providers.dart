import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import '../categorias/categories_provider.dart';
import '../familia/family_providers.dart';
import 'relatorios_controller.dart';

/// O período escolhido, terminando no mês de hoje.
final reportPeriodProvider = Provider<ReportPeriod>((ref) {
  final range = ref.watch(
    relatoriosControllerProvider.select((view) => view.range),
  );
  return ReportPeriod(
    currentMonth: Month.of(ref.watch(clockProvider)()),
    range: range,
  );
});

/// Entradas e saídas por mês e categoria no período, somadas no banco.
final categoryMonthTotalsProvider = StreamProvider<List<CategoryMonthTotal>>((
  ref,
) {
  final period = ref.watch(reportPeriodProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchCategoryTotals(from: period.first, to: period.last);
});

/// Gastos por tag no período.
final tagTotalsProvider = StreamProvider<List<TagTotal>>((ref) {
  final period = ref.watch(reportPeriodProvider);
  return ref
      .watch(reportRepositoryProvider)
      .watchTagTotals(from: period.first, to: period.last);
});

/// O fluxo de caixa do período, com os indicadores.
final cashFlowReportProvider = Provider<AsyncValue<CashFlowReport>>((ref) {
  final period = ref.watch(reportPeriodProvider);
  final totals = ref.watch(categoryMonthTotalsProvider);
  final categories = ref.watch(categoriesProvider);
  return whenAllLoaded(
    [totals, categories],
    () => CashFlowReport.build(
      period: period,
      totals: totals.requireValue,
      categoriesById: _byId(categories.requireValue),
    ),
  );
});

/// A tendência por categoria de um lado (saídas ou entradas), nos meses do
/// fluxo de caixa, pelo maior total.
final categoryTrendProvider =
    Provider.family<AsyncValue<CategoryTrendReport>, TrendSide>((ref, side) {
      final cashFlow = ref.watch(cashFlowReportProvider);
      final totals = ref.watch(categoryMonthTotalsProvider);
      final categories = ref.watch(categoriesProvider);
      return whenAllLoaded(
        [cashFlow, totals, categories],
        () => CategoryTrendReport.build(
          side: side,
          months: [
            for (final month in cashFlow.requireValue.months) month.month,
          ],
          totals: totals.requireValue,
          categoriesById: _byId(categories.requireValue),
        ),
      );
    });

/// A tendência que a tela mostra: o lado e a ordem escolhidos.
final visibleCategoryTrendProvider = Provider<AsyncValue<CategoryTrendReport>>((
  ref,
) {
  final (side, sort) = ref.watch(
    relatoriosControllerProvider.select(
      (view) => (view.trendSide, view.trendSort),
    ),
  );
  return ref
      .watch(categoryTrendProvider(side))
      .whenData((trend) => trend.sortedBy(sort));
});

/// Exportar só faz sentido com tudo carregado e algum lançamento no
/// período.
final canExportProvider = Provider<bool>((ref) {
  final cashFlow = ref.watch(cashFlowReportProvider).value;
  return cashFlow != null &&
      !cashFlow.isEmpty &&
      ref.watch(categoryTrendProvider(TrendSide.expenses)).hasValue &&
      ref.watch(categoryTrendProvider(TrendSide.income)).hasValue &&
      ref.watch(tagTotalsProvider).hasValue;
});

/// "Tentar de novo" depois de um erro: lê de novo o que os relatórios usam.
void retryReports(WidgetRef ref) => ref
  ..invalidate(categoryMonthTotalsProvider)
  ..invalidate(tagTotalsProvider)
  ..invalidate(personMonthIncomesProvider)
  ..invalidate(categoriesProvider);

Map<String, Category> _byId(List<Category> categories) => {
  for (final category in categories) category.id: category,
};
