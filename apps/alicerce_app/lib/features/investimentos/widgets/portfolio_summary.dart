import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/chart_palette.dart';
import '../../../ui/app_card.dart';
import '../../../ui/donut_chart.dart';

/// A carteira em resumo (INV-09): três roscas, por categoria, por classe e
/// por objetivo, cada uma com a legenda de valores e percentuais.
class PortfolioSummary extends StatelessWidget {
  const PortfolioSummary({super.key, required this.portfolio});

  final InvestmentPortfolio portfolio;

  static const _threeColumnsMinWidth = 960.0;
  static const _twoColumnsMinWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _DonutCard(
        title: 'Por categoria',
        slices: portfolio.byCategory(),
        total: portfolio.total,
      ),
      _DonutCard(
        title: 'Por classe',
        slices: portfolio.byAssetClass(),
        total: portfolio.total,
      ),
      _DonutCard(
        title: 'Por objetivo',
        slices: portfolio.byGoal(),
        total: portfolio.total,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final perRow = width >= _threeColumnsMinWidth
            ? 3
            : width >= _twoColumnsMinWidth
            ? 2
            : 1;
        final cardWidth = (width - AppSizes.gridGap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: AppSizes.gridGap,
          runSpacing: AppSizes.gridGap,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}

class _DonutCard extends StatelessWidget {
  const _DonutCard({
    required this.title,
    required this.slices,
    required this.total,
  });

  final String title;
  final List<PortfolioSlice> slices;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      title: title,
      child: DonutChart(
        total: total,
        slices: [
          for (final (rank, slice) in slices.indexed)
            DonutSlice(
              label: slice.label,
              value: slice.balance,
              color: slice.label == InvestmentPortfolio.otherSlicesLabel
                  ? colors.faint
                  : ChartPalette.colorOf(rank),
            ),
        ],
      ),
    );
  }
}
