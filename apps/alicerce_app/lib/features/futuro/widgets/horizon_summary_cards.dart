import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../../../ui/progress_bar.dart';

/// A visão Resumo (FUT-12): um cartão por prazo, curto, médio e longo, com
/// o que falta guardar por mês. Só projetos ativos e com a data por vir.
class HorizonSummaryCards extends StatelessWidget {
  const HorizonSummaryCards({super.key, required this.summaries});

  final List<ProjectHorizonSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              for (final summary in summaries) _HorizonCard(summary: summary),
            ];
            if (constraints.maxWidth < AppSizes.twoColumnsMinWidth) {
              return Column(spacing: AppSizes.gridGap, children: cards);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.gridGap,
              children: [for (final card in cards) Expanded(child: card)],
            );
          },
        ),
        Text(
          'Entram só projetos ativos com data a partir deste mês.',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
      ],
    );
  }
}

class _HorizonCard extends StatelessWidget {
  const _HorizonCard({required this.summary});

  final ProjectHorizonSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final horizon = summary.horizon;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text.rich(
            TextSpan(
              text: horizon.label,
              style: AppTypography.cardTitle().copyWith(color: colors.ink2),
              children: [
                TextSpan(
                  text: ' (${horizon.description})',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          Text(
            Formatters.count(
              summary.projectCount,
              'projeto ativo',
              'projetos ativos',
            ),
            style: AppTypography.body().copyWith(color: colors.muted),
          ),
          MoneyText(summary.target, size: 27),
          ProgressBar(ratio: summary.allocatedRatio, color: colors.positive),
          Text(
            summary.target.isPositive
                ? '${Formatters.percent(summary.allocatedRatio)} da meta guardado'
                : 'Nenhuma meta neste prazo',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
          _AmountLine(label: 'Alocado', value: summary.allocated),
          _AmountLine(label: 'Guardar por mês', value: summary.monthlySaving),
        ],
      ),
    );
  }
}

class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.label, required this.value});

  final String label;
  final Money value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.body().copyWith(color: context.colors.muted),
        ),
        MoneyText(value, size: 14),
      ],
    );
  }
}
