import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_sizes.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/money_text.dart';

/// Indicadores do plano (PLA-01): renda média, gastos médios e quanto
/// sobra. Sem dados ainda, mostram "—".
class PlanKpis extends StatelessWidget {
  const PlanKpis({super.key, required this.summary});

  final PlanSummary? summary;

  static const _stackedBelowWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    final tiles = [
      KpiTile(
        label: 'Renda média',
        icon: LucideIcons.arrowDownLeft,
        value: _amountOrDash(summary?.averageIncome),
        caption: const Text('Soma das médias de renda'),
      ),
      KpiTile(
        label: 'Gastos médios',
        icon: LucideIcons.arrowUpRight,
        value: _amountOrDash(summary == null ? null : -summary.averageExpense),
        caption: const Text('Gastos e investimentos por mês'),
      ),
      KpiTile(
        label: 'Saldo do plano',
        icon: LucideIcons.scale,
        value: _amountOrDash(summary?.balance),
        caption: summary == null ? null : Text(_balanceCaption(summary)),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < _stackedBelowWidth
          ? Column(spacing: AppSizes.gridGap, children: tiles)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.gridGap,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
    );
  }

  /// O texto repete o que a cor diz, para quem não distingue cores.
  static String _balanceCaption(PlanSummary summary) {
    if (summary.balance.isNegative) return 'Gastam mais do que ganham';
    if (summary.balance.isZero) return 'Renda e gastos empatados';
    return 'Sobra por mês, pelas médias';
  }

  static Widget _amountOrDash(Money? value) => value == null
      ? const Text('—')
      : MoneyText(
          value,
          size: 26,
          weight: FontWeight.w600,
          tone: MoneyTone.signed,
        );
}
