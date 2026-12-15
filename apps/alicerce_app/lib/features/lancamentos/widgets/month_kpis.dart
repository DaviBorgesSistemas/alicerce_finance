import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_sizes.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/month_comparison.dart';
import '../../../ui/money_text.dart';

/// Indicadores do mês: entradas e saídas (comparadas com o mês anterior) e
/// o saldo informado nas contas. Sem dados ainda, mostram "—".
class MonthKpis extends StatelessWidget {
  const MonthKpis({
    super.key,
    required this.month,
    required this.summary,
    required this.previousSummary,
    required this.accountsBalance,
  });

  final Month month;
  final MonthSummary? summary;
  final MonthSummary? previousSummary;
  final Money? accountsBalance;

  @override
  Widget build(BuildContext context) {
    final previousMonthName = Formatters.monthName(month.previous);
    final (summary, previous) = (this.summary, previousSummary);
    final tiles = [
      KpiTile(
        label: 'Entradas',
        icon: LucideIcons.arrowDownLeft,
        value: _amountOrDash(summary?.income, MoneyTone.signed),
        caption: summary == null || previous == null
            ? null
            : MonthComparison(
                current: summary.income,
                previous: previous.income,
                previousMonthName: previousMonthName,
                isIncreaseGood: true,
              ),
      ),
      KpiTile(
        label: 'Saídas',
        icon: LucideIcons.arrowUpRight,
        value: _amountOrDash(
          summary == null ? null : -summary.expense,
          MoneyTone.signed,
        ),
        caption: summary == null || previous == null
            ? null
            : MonthComparison(
                current: summary.expense,
                previous: previous.expense,
                previousMonthName: previousMonthName,
                isIncreaseGood: false,
              ),
      ),
      KpiTile(
        label: 'Saldo nas contas',
        icon: LucideIcons.wallet,
        value: _amountOrDash(accountsBalance, MoneyTone.neutral),
        caption: const Text('Informado em Contas e cartões'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 720
          ? Column(spacing: AppSizes.gridGap, children: tiles)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSizes.gridGap,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
    );
  }

  static Widget _amountOrDash(Money? value, MoneyTone tone) =>
      value == null ? const Text('—') : MoneyText(value, size: 26, tone: tone);
}
