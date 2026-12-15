import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';
import 'income_expense_chart.dart';

/// "Renda × gastos" (PLA-02): o gráfico do plano de hoje pelas médias
/// ("Atual") ou pelas metas ("Com metas"), com legenda e o resumo em texto.
class IncomeExpenseCard extends ConsumerWidget {
  const IncomeExpenseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider);
    final basis = ref.watch(
      planoControllerProvider.select((view) => view.chartBasis),
    );
    return AppCard(
      title: 'Renda × gastos',
      trailing: SegmentedButton<PlanBasis>(
        segments: const [
          ButtonSegment(value: PlanBasis.average, label: Text('Atual')),
          ButtonSegment(value: PlanBasis.goal, label: Text('Com metas')),
        ],
        selected: {basis},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => ref
            .read(planoControllerProvider.notifier)
            .showChartBasis(selection.single),
      ),
      child: switch (plan) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar o gráfico do plano.',
          onRetry: () => ref
            ..invalidate(budgetHistoryProvider)
            ..invalidate(categoriesProvider),
        ),
        AsyncData(:final value) => _ChartContent(
          bars: IncomeExpenseBars.of(value.summary, basis),
          basis: basis,
          incomeColor: _incomeColorOf(value, fallback: context.colors.positive),
        ),
        _ => const SkeletonLines(count: 1, lineHeight: 290),
      },
    );
  }

  /// A cor da classificação de renda da família.
  static Color _incomeColorOf(CurrentPlan plan, {required Color fallback}) {
    for (final category in plan.categories) {
      if (category.group.kind == CategoryGroupKind.income) {
        return colorFromHex(category.group.colorHex);
      }
    }
    return fallback;
  }
}

class _ChartContent extends StatelessWidget {
  const _ChartContent({
    required this.bars,
    required this.basis,
    required this.incomeColor,
  });

  final IncomeExpenseBars bars;
  final PlanBasis basis;
  final Color incomeColor;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return EmptyState(
        icon: LucideIcons.chartColumn,
        message: switch (basis) {
          PlanBasis.average =>
            'O gráfico aparece quando o plano tiver médias. Use "Recalcular '
                'médias" ou "Editar" numa classificação.',
          PlanBasis.goal =>
            'Ainda não há metas no plano. Defina as metas para comparar a '
                'renda com os gastos pretendidos.',
        },
      );
    }
    final summary = _summaryText();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Semantics(
          label: summary,
          container: true,
          child: IncomeExpenseChart(bars: bars, incomeColor: incomeColor),
        ),
        _Legend(bars: bars, incomeColor: incomeColor),
        ExcludeSemantics(
          child: Text(
            summary,
            style: AppTypography.small().copyWith(color: context.colors.ink2),
          ),
        ),
      ],
    );
  }

  /// O que o gráfico mostra, em texto: o resumo para leitores de tela e
  /// para quem não distingue as cores.
  String _summaryText() {
    final source = switch (basis) {
      PlanBasis.average => 'Pelas médias',
      PlanBasis.goal => 'Pelas metas',
    };
    final balance = bars.income - bars.expense;
    final outcome = balance.isNegative
        ? 'faltam ${Formatters.money(-balance)} por mês'
        : 'sobram ${Formatters.money(balance)} por mês';
    return '$source, a renda é de ${Formatters.money(bars.income)} e os '
        'gastos, ${Formatters.money(bars.expense)}: $outcome.';
  }
}

/// Nomes na ordem dos blocos (de baixo para cima), sem repetir valores.
class _Legend extends StatelessWidget {
  const _Legend({required this.bars, required this.incomeColor});

  final IncomeExpenseBars bars;
  final Color incomeColor;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 6,
      children: [
        _LegendItem(color: incomeColor, name: 'Renda'),
        for (final segment in bars.segments)
          _LegendItem(
            color: colorFromHex(segment.group.colorHex),
            name: segment.group.name,
          ),
      ],
    ),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.name});

  final Color color;
  final String name;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 7,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      Text(
        name,
        style: AppTypography.small().copyWith(color: context.colors.ink2),
      ),
    ],
  );
}
