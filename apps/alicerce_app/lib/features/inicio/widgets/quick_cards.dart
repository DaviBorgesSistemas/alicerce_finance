import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/link_button.dart';
import '../../../ui/money_text.dart';
import '../../../ui/month_comparison.dart';
import '../../investimentos/investimentos_providers.dart';
import '../inicio_actions.dart';
import '../inicio_providers.dart';

/// Cartões rápidos (SAU-12): entradas e saídas do mês comparadas com o
/// anterior, saldo nas contas e o total investido.
/// Quatro numa linha; em telas estreitas, dois por linha.
class QuickCards extends ConsumerWidget {
  const QuickCards({super.key});

  static const _twoPerRowWidth = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(homeMonthProvider);
    final summaries = ref.watch(homeMonthSummariesProvider).value;
    final balance = ref.watch(accountsBalanceProvider).value;
    final invested = ref.watch(portfolioProvider).value?.total;
    final monthName = Formatters.monthName(month);
    final previousName = Formatters.monthName(month.previous);
    final actions = InicioActions(context, ref);

    final tiles = [
      KpiTile(
        label: 'Entradas em $monthName',
        icon: LucideIcons.trendingUp,
        value: _amountOrDash(summaries?.current.income),
        caption: summaries == null
            ? null
            : MonthComparison(
                current: summaries.current.income,
                previous: summaries.previous.income,
                previousMonthName: previousName,
                isIncreaseGood: true,
              ),
      ),
      KpiTile(
        label: 'Saídas em $monthName',
        icon: LucideIcons.trendingDown,
        value: _amountOrDash(summaries?.current.expense),
        caption: summaries == null
            ? null
            : MonthComparison(
                current: summaries.current.expense,
                previous: summaries.previous.expense,
                previousMonthName: previousName,
                isIncreaseGood: false,
              ),
      ),
      KpiTile(
        label: 'Saldo nas contas',
        icon: LucideIcons.wallet,
        value: _amountOrDash(balance),
        caption: Align(
          alignment: Alignment.centerLeft,
          child: LinkButton(
            label: 'Ver contas',
            onPressed: () => actions.goTo(Destination.contas),
          ),
        ),
      ),
      KpiTile(
        label: 'Investimentos',
        icon: LucideIcons.chartColumn,
        value: _amountOrDash(invested),
        caption: Align(
          alignment: Alignment.centerLeft,
          child: LinkButton(
            label: 'Ver carteira',
            onPressed: () => actions.goTo(Destination.investimentos),
          ),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth < _twoPerRowWidth ? 2 : 4;
        return Column(
          spacing: AppSizes.gridGap,
          children: [
            for (var start = 0; start < tiles.length; start += perRow)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.gridGap,
                  children: [
                    for (final tile in tiles.skip(start).take(perRow))
                      Expanded(child: tile),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  static Widget _amountOrDash(Money? value) =>
      value == null ? const Text('—') : MoneyText(value, size: 25);
}
