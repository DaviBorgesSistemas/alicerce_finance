import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/navigation/destinations.dart';
import '../../../../app/theme/app_sizes.dart';
import '../../../../ui/app_card.dart';
import '../../../../ui/empty_state.dart';
import '../../../../ui/load_error.dart';
import '../../../../ui/skeleton_lines.dart';
import '../../annual_providers.dart';
import '../../relatorios_actions.dart';
import 'annual_categories_card.dart';
import 'annual_kpis.dart';
import 'annual_months_card.dart';
import 'annual_person_income_card.dart';
import 'annual_wealth_card.dart';

/// A aba "Anual" de Relatórios: "o que declarar do ano?". Indicadores, mês a
/// mês, categorias de entrada e de saída, renda por titular e a posição em
/// 31/12.
class AnnualReportSection extends ConsumerWidget {
  const AnnualReportSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(annualReportProvider);
    final wealth = ref.watch(annualWealthProvider);
    final year = ref.watch(selectedReportYearProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        AnnualKpis(report: report.value),
        ...switch (report) {
          AsyncValue(hasError: true) => [
            AppCard(
              child: LoadError(
                message: 'Não foi possível carregar o relatório anual.',
                onRetry: () => retryAnnualReport(ref),
              ),
            ),
          ],
          AsyncData(:final value) when value.isEmpty => [
            _NoTransactionsInYearCard(year: year),
          ],
          AsyncData(:final value) => [
            AnnualMonthsCard(
              report: value,
              onMonthTap: RelatoriosActions(context, ref).showMonth,
            ),
            AnnualCategoriesCard(report: value, side: AnnualSide.income),
            AnnualCategoriesCard(report: value, side: AnnualSide.expenses),
            AnnualPersonIncomeCard(report: value),
            ...switch (wealth) {
              AsyncValue(hasError: true) => [
                AppCard(
                  child: LoadError(
                    message: 'Não foi possível carregar o patrimônio.',
                    onRetry: () => ref.invalidate(annualWealthProvider),
                  ),
                ),
              ],
              AsyncData(:final value) => [AnnualWealthCard(wealth: value)],
              _ => [
                const AppCard(child: SkeletonLines(count: 3, lineHeight: 36)),
              ],
            },
          ],
          _ => [const AppCard(child: SkeletonLines(count: 1, lineHeight: 300))],
        },
      ],
    );
  }
}

/// Sem lançamentos no ano: diz o que aparece aqui e leva a Lançamentos.
class _NoTransactionsInYearCard extends StatelessWidget {
  const _NoTransactionsInYearCard({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) => AppCard(
    child: EmptyState(
      icon: LucideIcons.fileText,
      message:
          'O relatório anual soma as entradas e saídas do ano e mostra o '
          'patrimônio em 31/12. Ele aparece quando houver lançamentos em '
          '$year.',
      action: FilledButton.icon(
        onPressed: () => GoRouter.of(context).go(Destination.lancamentos.path),
        icon: const Icon(LucideIcons.arrowLeftRight, size: 16),
        label: const Text('Ir para Lançamentos'),
      ),
    ),
  );
}
