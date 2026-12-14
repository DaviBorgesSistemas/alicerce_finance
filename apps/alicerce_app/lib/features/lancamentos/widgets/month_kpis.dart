import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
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
            : _Comparison(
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
            : _Comparison(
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

/// "R$ 120,00 a mais que novembro", com seta e cor: verde quando a mudança
/// é boa (mais entrada, menos saída), vermelho quando é ruim.
class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.current,
    required this.previous,
    required this.previousMonthName,
    required this.isIncreaseGood,
  });

  final Money current;
  final Money previous;
  final String previousMonthName;
  final bool isIncreaseGood;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final difference = current - previous;
    if (difference.isZero) return Text('Igual a $previousMonthName');

    final isIncrease = difference.isPositive;
    final isGood = isIncrease == isIncreaseGood;
    final color = isGood ? colors.positive : colors.negative;
    return Row(
      spacing: 4,
      children: [
        Icon(
          isIncrease ? LucideIcons.trendingUp : LucideIcons.trendingDown,
          size: 15,
          color: color,
        ),
        Flexible(
          child: Text(
            '${Formatters.money(difference.abs())} '
            '${isIncrease ? 'a mais' : 'a menos'} que $previousMonthName',
            style: TextStyle(color: color),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
