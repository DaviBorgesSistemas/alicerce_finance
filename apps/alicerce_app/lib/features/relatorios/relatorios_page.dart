import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/navigation/destinations.dart';
import '../../app/theme/app_sizes.dart';
import '../../ui/app_card.dart';
import '../../ui/empty_state.dart';
import '../../ui/load_error.dart';
import '../../ui/skeleton_lines.dart';
import 'annual_providers.dart';
import 'relatorios_actions.dart';
import 'relatorios_controller.dart';
import 'relatorios_providers.dart';
import 'widgets/annual/annual_report_section.dart';
import 'widgets/cash_flow_card.dart';
import 'widgets/cash_flow_table_card.dart';
import 'widgets/category_trend_section.dart';
import 'widgets/person_income_card.dart';
import 'widgets/report_kpis.dart';
import 'widgets/report_toolbar.dart';
import 'widgets/tag_spending_card.dart';
import '../../app/theme/screen_size.dart';

/// Relatórios: "como o dinheiro andou?". Duas abas: **Período** ("nos
/// últimos meses": indicadores, fluxo de caixa em gráfico e em tabela, renda
/// por pessoa, tendência por categoria e gastos por tag) e **Anual** ("o que
/// declarar do ano?", em [AnnualReportSection]). A aba, o período ou o ano e
/// a exportação ficam no alto.
///
/// O gráfico e a tabela ficam lado a lado (proporção do protótipo,
/// 1,55 : 1) quando a tabela cabe inteira; senão, um embaixo do outro.
class RelatoriosPage extends ConsumerWidget {
  const RelatoriosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (tab, range) = ref.watch(
      relatoriosControllerProvider.select((view) => (view.tab, view.range)),
    );
    final controller = ref.read(relatoriosControllerProvider.notifier);
    final cashFlow = ref.watch(cashFlowReportProvider);
    final canExport = switch (tab) {
      ReportTab.period => ref.watch(canExportProvider),
      ReportTab.annual => ref.watch(canExportAnnualProvider),
    };
    final year = ref.watch(selectedReportYearProvider);
    final years = ref.watch(reportYearsProvider).value ?? [year];
    final yearIndex = years.indexOf(year);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.pagePadding,
        4,
        context.pagePadding,
        48,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.gridGap,
            children: [
              ReportToolbar(
                tab: tab,
                onTabChanged: controller.showTab,
                range: range,
                onRangeChanged: controller.showRange,
                year: year,
                onPreviousYear: yearIndex > 0
                    ? () => controller.showYear(years[yearIndex - 1])
                    : null,
                onNextYear: yearIndex >= 0 && yearIndex < years.length - 1
                    ? () => controller.showYear(years[yearIndex + 1])
                    : null,
                onExport: canExport
                    ? () => switch (tab) {
                        ReportTab.period => RelatoriosActions(
                          context,
                          ref,
                        ).exportCsv(),
                        ReportTab.annual => RelatoriosActions(
                          context,
                          ref,
                        ).exportAnnualCsv(),
                      }
                    : null,
              ),
              if (tab == ReportTab.annual)
                const AnnualReportSection()
              else ...[
                ReportKpis(report: cashFlow.value),
                ...switch (cashFlow) {
                  AsyncValue(hasError: true) => [
                    AppCard(
                      child: LoadError(
                        message: 'Não foi possível carregar os relatórios.',
                        onRetry: () => retryReports(ref),
                      ),
                    ),
                  ],
                  AsyncData(:final value) when value.isEmpty => [
                    const _NoTransactionsCard(),
                  ],
                  AsyncData(:final value) => [
                    _CashFlowArea(report: value),
                    const PersonIncomeCard(),
                    const CategoryTrendSection(),
                    const TagSpendingCard(),
                  ],
                  _ => [
                    const AppCard(
                      child: SkeletonLines(count: 1, lineHeight: 300),
                    ),
                  ],
                },
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// O gráfico e a tabela do fluxo de caixa, lado a lado quando cabem.
class _CashFlowArea extends ConsumerWidget {
  const _CashFlowArea({required this.report});

  final CashFlowReport report;

  static const _chartFlex = 155;
  static const _tableFlex = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chart = CashFlowCard(report: report);
    final table = CashFlowTableCard(
      report: report,
      onMonthTap: RelatoriosActions(context, ref).showMonth,
    );
    return LayoutBuilder(
      builder: (context, constraints) =>
          _tableWidthSideBySide(constraints.maxWidth) >=
              CashFlowTableCard.minimumWidth
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.gridGap,
              children: [
                Expanded(flex: _chartFlex, child: chart),
                Expanded(flex: _tableFlex, child: table),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSizes.gridGap,
              children: [chart, table],
            ),
    );
  }

  static double _tableWidthSideBySide(double availableWidth) =>
      (availableWidth - AppSizes.gridGap) *
      _tableFlex /
      (_chartFlex + _tableFlex);
}

/// Sem lançamentos no período: diz o que aparece aqui e leva a Lançamentos.
class _NoTransactionsCard extends StatelessWidget {
  const _NoTransactionsCard();

  @override
  Widget build(BuildContext context) => AppCard(
    child: EmptyState(
      icon: LucideIcons.chartLine,
      message:
          'Os relatórios mostram o fluxo de caixa e para onde vai o dinheiro '
          'mês a mês. Eles aparecem quando houver lançamentos no período.',
      action: FilledButton.icon(
        onPressed: () => GoRouter.of(context).go(Destination.lancamentos.path),
        icon: const Icon(LucideIcons.arrowLeftRight, size: 16),
        label: const Text('Ir para Lançamentos'),
      ),
    ),
  );
}
