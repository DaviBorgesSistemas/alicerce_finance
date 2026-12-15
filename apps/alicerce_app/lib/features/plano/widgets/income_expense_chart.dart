import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/chart_axis.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';

/// Barras do gráfico renda × gastos (PLA-02): a renda de um lado e, do
/// outro, os gastos empilhados por classificação, sobre um eixo só.
///
/// As cores das classificações não se distinguem bem entre si (decidido em
/// 14/12/2026 mantê-las até a tela Categorias), então a cor nunca vai
/// sozinha: cada bloco escreve o valor dentro, a legenda segue a ordem dos
/// blocos, há 2 px entre eles e a dica do mouse diz nome, valor e parte.
class IncomeExpenseChart extends StatelessWidget {
  const IncomeExpenseChart({
    super.key,
    required this.bars,
    required this.incomeColor,
  });

  final IncomeExpenseBars bars;
  final Color incomeColor;

  static const _plotHeight = 260.0;
  static const _axisWidth = 72.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ticks = axisTicks(
      bars.income > bars.expense ? bars.income : bars.expense,
    );
    final scale = _Scale(top: ticks.last, height: _plotHeight);
    final caption = AppTypography.small().copyWith(color: colors.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        SizedBox(
          height: _plotHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _axisWidth,
                child: _AxisLabels(ticks: ticks, scale: scale),
              ),
              Expanded(
                child: Stack(
                  children: [
                    for (final tick in ticks)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: scale.heightOf(tick),
                        child: Container(height: 1, color: colors.line),
                      ),
                    Positioned.fill(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: _Bar(
                              blocks: [
                                if (bars.income.isPositive)
                                  _BlockData(
                                    amount: bars.income,
                                    color: incomeColor,
                                    tooltip:
                                        'Renda: ${Formatters.money(bars.income)}',
                                  ),
                              ],
                              scale: scale,
                            ),
                          ),
                          Expanded(
                            child: _Bar(
                              blocks: [
                                for (final segment in bars.segments)
                                  _BlockData(
                                    amount: segment.amount,
                                    color: colorFromHex(segment.group.colorHex),
                                    tooltip: _segmentTooltip(segment),
                                  ),
                              ],
                              scale: scale,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            const SizedBox(width: _axisWidth),
            Expanded(
              child: Text('Renda', textAlign: TextAlign.center, style: caption),
            ),
            Expanded(
              child: Text(
                'Gastos',
                textAlign: TextAlign.center,
                style: caption,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _segmentTooltip(ExpenseSegment segment) {
    final percent = (bars.shareOf(segment) * 100).round();
    return '${segment.group.name}: ${Formatters.money(segment.amount)} '
        '($percent% dos gastos)';
  }
}

/// Converte valor em altura no gráfico.
final class _Scale {
  const _Scale({required this.top, required this.height});

  final Money top;
  final double height;

  double heightOf(Money value) =>
      top.isZero ? 0 : value.cents / top.cents * height;
}

final class _BlockData {
  const _BlockData({
    required this.amount,
    required this.color,
    required this.tooltip,
  });

  final Money amount;
  final Color color;
  final String tooltip;
}

class _AxisLabels extends StatelessWidget {
  const _AxisLabels({required this.ticks, required this.scale});

  final List<Money> ticks;
  final _Scale scale;

  static const _labelHalfHeight = 8.0;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.number(
      size: 11,
    ).copyWith(color: context.colors.muted);
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final tick in ticks)
            Positioned(
              right: 8,
              bottom: scale.heightOf(tick) - _labelHalfHeight,
              child: Text(Formatters.moneyRounded(tick), style: style),
            ),
        ],
      ),
    );
  }
}

/// Uma barra de blocos empilhados de baixo para cima, com 2 px de fundo
/// entre eles e cantos arredondados só no alto.
class _Bar extends StatelessWidget {
  const _Bar({required this.blocks, required this.scale});

  final List<_BlockData> blocks;
  final _Scale scale;

  static const _maxWidth = 120.0;
  static const _widthShare = 0.6;
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Center(
      child: SizedBox(
        width: math.min(_maxWidth, constraints.maxWidth * _widthShare),
        child: Column(
          verticalDirection: VerticalDirection.up,
          children: [
            for (final (index, block) in blocks.indexed)
              _Block(
                block: block,
                height: scale.heightOf(block.amount),
                gapAbove: index == blocks.length - 1 ? 0 : _gap,
                isTopmost: index == blocks.length - 1,
              ),
          ],
        ),
      ),
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({
    required this.block,
    required this.height,
    required this.gapAbove,
    required this.isTopmost,
  });

  final _BlockData block;
  final double height;
  final double gapAbove;
  final bool isTopmost;

  /// Abaixo disso o valor não cabe dentro do bloco; fica na dica e na
  /// tabela de médias.
  static const _minHeightForLabel = 22.0;
  static const _cornerRadius = Radius.circular(4);

  @override
  Widget build(BuildContext context) {
    final drawnHeight = math.max(0.0, height - gapAbove);
    return Padding(
      padding: EdgeInsets.only(top: gapAbove),
      child: Tooltip(
        message: block.tooltip,
        child: Container(
          height: drawnHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: block.color,
            borderRadius: isTopmost
                ? const BorderRadius.vertical(top: _cornerRadius)
                : null,
          ),
          child: drawnHeight < _minHeightForLabel
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ExcludeSemantics(
                    child: Text(
                      Formatters.moneyRounded(block.amount),
                      style:
                          AppTypography.number(
                            size: 12,
                            weight: FontWeight.w700,
                          ).copyWith(
                            color: readableTextOn(
                              block.color,
                              dark: context.colors.ink,
                            ),
                          ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
