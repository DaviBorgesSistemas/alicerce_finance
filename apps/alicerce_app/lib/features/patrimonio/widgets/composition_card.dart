import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/chart_palette.dart';
import '../../../ui/app_card.dart';
import '../../../ui/donut_chart.dart';
import '../patrimonio_providers.dart';

/// "Composição" (PAT-06): de onde vêm os ativos, em rosca. A cor é a da
/// posição da fatia; a legenda sempre traz nome, valor e percentual.
class CompositionCard extends ConsumerWidget {
  const CompositionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netWorth = ref.watch(netWorthProvider).value;
    if (netWorth == null) return const SizedBox.shrink();
    final parts = netWorth.composition();
    return AppCard(
      title: 'Composição',
      child: parts.isEmpty
          ? Text(
              'Quando houver saldo em conta, investimentos ou bens, a '
              'composição dos ativos aparece aqui.',
              style: AppTypography.body().copyWith(color: context.colors.muted),
            )
          : DonutChart(
              size: 170,
              thickness: 28,
              total: netWorth.assets,
              slices: [
                for (final (rank, part) in parts.indexed)
                  DonutSlice(
                    label: part.component.label,
                    value: part.amount,
                    color: ChartPalette.colorOf(rank),
                  ),
              ],
            ),
    );
  }
}
