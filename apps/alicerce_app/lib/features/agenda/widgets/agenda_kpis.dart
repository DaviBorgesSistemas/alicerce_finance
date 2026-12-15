import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_sizes.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/money_text.dart';
import '../agenda_month.dart';

/// Indicadores do mês da Agenda: entradas e saídas já lançadas e, do mês
/// atual em diante, quanto falta pagar e o saldo previsto para o fim do
/// mês. Num mês passado, o resultado do mês no lugar dos dois últimos.
/// Sem dados ainda, mostram "—".
class AgendaKpis extends StatelessWidget {
  const AgendaKpis({super.key, required this.month});

  final AgendaMonth? month;

  static const _stackedBelowWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final month = this.month;
    final launchedLabel = month?.tense == MonthTense.future
        ? 'lançadas'
        : 'realizadas';
    final remaining = month?.remaining;
    final projectedBalance = month?.projectedBalance;
    final tiles = [
      KpiTile(
        label: 'Entradas $launchedLabel',
        icon: LucideIcons.arrowDownLeft,
        value: _amountOrDash(month?.summary.income, tone: MoneyTone.signed),
        caption: month == null ? null : Text(_launchedCaption(month)),
      ),
      KpiTile(
        label: 'Saídas $launchedLabel',
        icon: LucideIcons.arrowUpRight,
        value: _amountOrDash(
          month == null ? null : -month.summary.expense,
          tone: MoneyTone.signed,
        ),
        caption: month == null ? null : Text(_launchedCaption(month)),
      ),
      if (month != null && month.tense == MonthTense.past)
        KpiTile(
          label: 'Resultado do mês',
          icon: LucideIcons.scale,
          value: _amountOrDash(month.summary.net, tone: MoneyTone.signed),
          caption: Text(_netCaption(month.summary.net)),
        )
      else ...[
        KpiTile(
          label: month?.tense == MonthTense.future
              ? 'A pagar no mês'
              : 'Ainda a pagar até o fim do mês',
          icon: LucideIcons.calendarClock,
          value: _amountOrDash(remaining?.toPay),
          caption: remaining == null ? null : Text(_toPayCaption(remaining)),
        ),
        KpiTile(
          label: 'Saldo previsto no fim do mês',
          icon: LucideIcons.wallet,
          value: _amountOrDash(projectedBalance, tone: MoneyTone.signed),
          caption: const Text('Saldo nas contas hoje + previstos'),
        ),
      ],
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

  /// "Lançadas em dezembro".
  static String _launchedCaption(AgendaMonth month) =>
      'Lançadas em ${Formatters.monthName(month.month)}';

  /// "2 compromissos · a receber R$ 8.500,00".
  static String _toPayCaption(CashOutlook outlook) => [
    Formatters.count(outlook.paymentCount, 'compromisso', 'compromissos'),
    if (outlook.toReceive.isPositive)
      'a receber ${Formatters.money(outlook.toReceive)}',
  ].join(' · ');

  /// O texto repete o que a cor diz, para quem não distingue cores.
  static String _netCaption(Money net) {
    if (net.isNegative) return 'Saiu mais do que entrou';
    if (net.isZero) return 'Entradas e saídas empatadas';
    return 'Sobrou no mês';
  }

  static Widget _amountOrDash(
    Money? value, {
    MoneyTone tone = MoneyTone.neutral,
  }) => value == null
      ? const Text('—')
      : MoneyText(value, size: 26, weight: FontWeight.w600, tone: tone);
}
