import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/money_text.dart';
import '../report_texts.dart';

/// Indicadores do período: entrada e saída médias, taxa de poupança e
/// melhor mês, todos só dos meses fechados. Carregando ou sem mês fechado,
/// mostram "—".
class ReportKpis extends StatelessWidget {
  const ReportKpis({super.key, required this.report});

  final CashFlowReport? report;

  /// Abaixo disso, dois por linha; bem abaixo, um por linha.
  static const _twoPerRowBelowWidth = 900.0;
  static const _onePerRowBelowWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final report = this.report;
    final basis = report == null || report.averageIncome == null
        ? null
        : Text(ReportTexts.closedMonthsBasis(report));
    final tiles = [
      KpiTile(
        label: 'Entrada média mensal',
        icon: LucideIcons.arrowDownLeft,
        value: _amountOrDash(report?.averageIncome),
        caption: basis,
      ),
      KpiTile(
        label: 'Saída média mensal',
        icon: LucideIcons.arrowUpRight,
        value: _amountOrDash(switch (report?.averageExpense) {
          null => null,
          final expense => -expense,
        }),
        caption: basis,
      ),
      KpiTile(
        label: 'Taxa de poupança',
        icon: LucideIcons.piggyBank,
        value: _SavingsRate(rate: report?.savingsRate),
        caption: switch (report?.savingsLevel) {
          null => const Text('O que sobra das entradas'),
          final level => Text(ReportTexts.savingsLevel(level)),
        },
      ),
      KpiTile(
        label: 'Melhor mês',
        icon: LucideIcons.trophy,
        value: Text(switch (report?.bestMonth) {
          null => '—',
          final best => Formatters.monthTitle(best.month),
        }, style: AppTypography.figure(size: 20)),
        caption: switch (report?.bestMonth) {
          null => null,
          final best => Text('Resultado de ${Formatters.money(best.net)}'),
        },
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth < _onePerRowBelowWidth
            ? 1
            : constraints.maxWidth < _twoPerRowBelowWidth
            ? 2
            : tiles.length;
        return Column(
          spacing: AppSizes.gridGap,
          children: [
            for (var start = 0; start < tiles.length; start += perRow)
              // Mesma altura para todos da linha, mesmo com legendas
              // de tamanhos diferentes.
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

  static Widget _amountOrDash(Money? value) => value == null
      ? const Text('—')
      : MoneyText(
          value,
          size: 26,
          weight: FontWeight.w600,
          tone: MoneyTone.signed,
        );
}

/// A taxa em porcentagem; negativa em vermelho, com o sinal escrito.
class _SavingsRate extends StatelessWidget {
  const _SavingsRate({required this.rate});

  final double? rate;

  @override
  Widget build(BuildContext context) {
    final rate = this.rate;
    if (rate == null) return const Text('—');
    return Text(
      Formatters.percent(rate).replaceFirst('-', '−'),
      style: rate.isNegative ? TextStyle(color: context.colors.negative) : null,
    );
  }
}
