import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/section_header.dart';
import '../../../ui/skeleton_lines.dart';
import '../relatorios_actions.dart';
import '../relatorios_controller.dart';
import '../relatorios_providers.dart';
import '../report_texts.dart';
import 'category_trend_table.dart';

/// "Tendência por categoria": saídas ou entradas, a ordem e a tabela mês a
/// mês.
class CategoryTrendSection extends ConsumerWidget {
  const CategoryTrendSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(relatoriosControllerProvider);
    final controller = ref.read(relatoriosControllerProvider.notifier);
    final trend = ref.watch(visibleCategoryTrendProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Tendência por categoria',
          actions: [
            SegmentedButton<TrendSide>(
              segments: const [
                ButtonSegment(value: TrendSide.expenses, label: Text('Saídas')),
                ButtonSegment(value: TrendSide.income, label: Text('Entradas')),
              ],
              selected: {view.trendSide},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  controller.showTrendSide(selection.single),
            ),
            _SortMenu(sort: view.trendSort, onChanged: controller.sortTrendBy),
          ],
        ),
        AppCard(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: switch (trend) {
            AsyncValue(hasError: true) => LoadError(
              message: 'Não foi possível carregar a tendência por categoria.',
              onRetry: () => retryReports(ref),
            ),
            AsyncData(:final value) when value.isEmpty => EmptyState(
              icon: LucideIcons.chartLine,
              message: switch (view.trendSide) {
                TrendSide.expenses =>
                  'Sem saídas categorizadas no período. Categorize os '
                      'lançamentos para ver para onde vai o dinheiro.',
                TrendSide.income => 'Sem entradas categorizadas no período.',
              },
            ),
            AsyncData(:final value) => CategoryTrendTable(
              trend: value,
              onCategoryTap: (row) => RelatoriosActions(
                context,
                ref,
              ).showCategory(row, value.months),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSizes.gridGap),
              child: SkeletonLines(count: 4, lineHeight: 40),
            ),
          },
        ),
      ],
    );
  }
}

/// A ordem das linhas, numa lista de opções.
class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.sort, required this.onChanged});

  final TrendSort sort;
  final ValueChanged<TrendSort> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Ordenar categorias',
      child: Container(
        height: AppSizes.minimumTapTarget,
        // Cabe o nome mais longo ("Maior alta no último mês fechado"); em
        // telas estreitas encolhe e o texto é cortado.
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.line2),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<TrendSort>(
            value: sort,
            isExpanded: true,
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            style: AppTypography.body().copyWith(color: colors.ink),
            icon: const Icon(LucideIcons.chevronDown, size: 16),
            items: [
              for (final option in TrendSort.values)
                DropdownMenuItem(
                  value: option,
                  child: Text(
                    ReportTexts.trendSortLabel(option),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) onChanged(value);
            },
          ),
        ),
      ),
    );
  }
}
