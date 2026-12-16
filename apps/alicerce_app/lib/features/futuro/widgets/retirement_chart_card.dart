import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../retirement_controller.dart';
import 'retirement_chart.dart';
import 'retirement_settings_form.dart';

/// O cartão "Independência financeira": escolha do intervalo (FUT-04), botão
/// das configurações (FUT-08), o gráfico por idade (FUT-03) e a legenda.
class RetirementChartCard extends ConsumerWidget {
  const RetirementChartCard({super.key, required this.projection});

  final RetirementProjection projection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final range = ref.watch(retirementChartRangeProvider);
    final showNegatives = ref.watch(retirementShowNegativesProvider);
    final points = range.filter(projection.points, projection.currentAge);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Independência financeira',
                  style: AppTypography.cardTitle().copyWith(color: colors.ink),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<RetirementChartRange>(
                    segments: [
                      for (final option in RetirementChartRange.values)
                        ButtonSegment(value: option, label: Text(option.label)),
                    ],
                    selected: {range},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) => ref
                        .read(retirementChartRangeProvider.notifier)
                        .show(selection.single),
                  ),
                  FilterChip(
                    label: const Text('Negativos'),
                    tooltip:
                        'Mostrar o patrimônio abaixo de zero depois de '
                        'esgotar',
                    selected: showNegatives,
                    onSelected: (isSelected) => ref
                        .read(retirementShowNegativesProvider.notifier)
                        .show(isShown: isSelected),
                  ),
                  IconButton(
                    tooltip: 'Configurações do simulador',
                    icon: const Icon(LucideIcons.settings, size: 18),
                    onPressed: () => showRetirementSettings(context),
                  ),
                ],
              ),
            ],
          ),
          if (points.length >= 2)
            RetirementChart(
              points: points,
              retireAge: projection.plan.retireAge,
              showNegatives: showNegatives,
            ),
          const _Legend(),
          Text(
            _summaryOf(projection),
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }

  /// "Aos 65 anos, R$ 1.250.000,00 de R$ 1.800.000,00 necessários." O
  /// gráfico em texto, para quem não enxerga as curvas.
  static String _summaryOf(RetirementProjection projection) {
    final age = projection.plan.retireAge;
    final projected = Formatters.money(projection.projectedAtRetirement);
    final atRetirement = projection.hasGoal
        ? 'Aos $age anos, $projected de '
              '${Formatters.money(projection.requiredCapital)} necessários.'
        : 'Aos $age anos, o patrimônio projetado é de $projected.';
    final depletionAge = projection.depletionAge;
    if (depletionAge == null) return atRetirement;
    return '$atRetirement Com os saques, o patrimônio acaba aos '
        '$depletionAge anos.';
  }
}

/// Legenda das três séries; o símbolo tem a forma da série (quadrado para
/// área, traço para linha), então a cor não está sozinha.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: 18,
      runSpacing: 6,
      children: [
        _LegendItem(
          label: 'Patrimônio total projetado',
          color: colors.lime.withValues(alpha: 0.45),
        ),
        _LegendItem(
          label: 'Principal investido',
          color: colors.forest3.withValues(alpha: 0.55),
        ),
        _LegendItem(
          label: 'Aposentadoria ideal',
          color: colors.orange,
          isLine: true,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    this.isLine = false,
  });

  final String label;
  final Color color;
  final bool isLine;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(
        width: 12,
        height: isLine ? 3 : 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      Text(
        label,
        style: AppTypography.small().copyWith(color: context.colors.ink2),
      ),
    ],
  );
}
