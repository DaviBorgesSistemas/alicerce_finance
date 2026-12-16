import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_sizes.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/kpi_tile.dart';
import '../../../../ui/money_text.dart';
import '../../report_texts.dart';

/// Indicadores do ano: entradas, saídas, resultado e taxa de poupança.
/// Carregando, mostram "—".
class AnnualKpis extends StatelessWidget {
  const AnnualKpis({super.key, required this.report});

  final AnnualReport? report;

  /// Abaixo disso, dois por linha; bem abaixo, um por linha.
  static const _twoPerRowBelowWidth = 900.0;
  static const _onePerRowBelowWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final report = this.report;
    final basis = Text(
      report == null || !report.isInProgress
          ? 'No ano todo'
          : 'De janeiro até hoje',
    );
    final tiles = [
      KpiTile(
        label: 'Entradas no ano',
        icon: LucideIcons.arrowDownLeft,
        value: _amountOrDash(report?.income),
        caption: basis,
      ),
      KpiTile(
        label: 'Saídas no ano',
        icon: LucideIcons.arrowUpRight,
        value: _amountOrDash(switch (report?.expense) {
          null => null,
          final expense => -expense,
        }),
        caption: basis,
      ),
      KpiTile(
        label: 'Resultado do ano',
        icon: LucideIcons.scale,
        value: _amountOrDash(report?.net),
        caption: const Text('Entradas menos saídas'),
      ),
      KpiTile(
        label: 'Taxa de poupança',
        icon: LucideIcons.piggyBank,
        value: _SavingsRate(rate: report?.savingsRate),
        caption: switch (report?.savingsLevel) {
          null => const Text('O que sobrou das entradas'),
          final level => Text(ReportTexts.savingsLevel(level)),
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

class _SavingsRate extends StatelessWidget {
  const _SavingsRate({required this.rate});

  final double? rate;

  @override
  Widget build(BuildContext context) {
    final rate = this.rate;
    if (rate == null) return const Text('—');
    return Text(
      Formatters.percent(rate),
      style: rate.isNegative ? TextStyle(color: context.colors.negative) : null,
    );
  }
}
