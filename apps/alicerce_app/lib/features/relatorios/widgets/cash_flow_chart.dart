import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/chart_axis.dart';
import '../../../ui/format/formatters.dart';
import '../report_texts.dart';

/// Gráfico do fluxo de caixa: em cada mês, a barra das entradas (sempre à
/// esquerda) e a das saídas, e a linha do resultado, num eixo só em reais.
///
/// Verde e laranja ficam no limite para quem não distingue cores (ΔE 6,6
/// no validador), então a cor nunca vai sozinha: a posição das barras é
/// fixa, há espaço entre elas, a legenda e a dica dizem o que é cada uma e
/// a tabela ao lado traz os mesmos números.
class CashFlowChart extends StatelessWidget {
  const CashFlowChart({super.key, required this.months});

  final List<CashFlowMonth> months;

  static const _plotHeight = 240.0;
  static const _axisWidth = 72.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final largest = months
        .expand((month) => [month.income, month.expense, month.net])
        .reduce((largest, value) => value > largest ? value : largest);
    final smallestNet = months
        .map((month) => month.net)
        .reduce((smallest, value) => value < smallest ? value : smallest);
    final ticks = axisTicks(largest, lowest: smallestNet);
    final scale = _Scale(
      lowest: ticks.first,
      highest: ticks.last,
      height: _plotHeight,
    );

    return ExcludeSemantics(
      child: Column(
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
                          bottom: scale.positionOf(tick),
                          child: Container(
                            height: 1,
                            color: tick.isZero ? colors.line2 : colors.line,
                          ),
                        ),
                      Positioned.fill(
                        child: Row(
                          children: [
                            for (final month in months)
                              Expanded(
                                child: _MonthColumn(month: month, scale: scale),
                              ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _NetLinePainter(
                              nets: [for (final month in months) month.net],
                              scale: scale,
                              lineColor: colors.forest,
                              markerFill: colors.surface,
                            ),
                          ),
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
              for (final month in months)
                // Com 13 meses numa coluna estreita, o rótulo encolhe em vez
                // de quebrar a linha.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Formatters.monthShort(month.month),
                      maxLines: 1,
                      style: AppTypography.small().copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Converte valor em altura a partir da base do gráfico.
final class _Scale {
  const _Scale({
    required this.lowest,
    required this.highest,
    required this.height,
  });

  final Money lowest;
  final Money highest;
  final double height;

  double positionOf(Money value) =>
      (value.cents - lowest.cents) / (highest.cents - lowest.cents) * height;

  double get zeroPosition => positionOf(Money.zero);

  double heightOf(Money amount) => positionOf(amount) - zeroPosition;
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final tick in ticks)
          Positioned(
            right: 8,
            bottom: scale.positionOf(tick) - _labelHalfHeight,
            child: Text(Formatters.moneyRounded(tick), style: style),
          ),
      ],
    );
  }
}

/// As duas barras de um mês e a área da dica, do tamanho da coluna inteira
/// (alvo maior que as barras), que fica realçada sob o mouse.
class _MonthColumn extends StatefulWidget {
  const _MonthColumn({required this.month, required this.scale});

  final CashFlowMonth month;
  final _Scale scale;

  @override
  State<_MonthColumn> createState() => _MonthColumnState();
}

class _MonthColumnState extends State<_MonthColumn> {
  var _isHovered = false;

  static const _maxBarWidth = 26.0;
  static const _barWidthShare = 0.3;

  /// Metade do espaço entre as duas barras.
  static const _halfGap = 2.0;
  static const _cornerRadius = Radius.circular(4);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scale = widget.scale;
    return Tooltip(
      message: ReportTexts.monthTooltip(widget.month),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final barWidth = math.min(
              _maxBarWidth,
              constraints.maxWidth * _barWidthShare,
            );
            final center = constraints.maxWidth / 2;
            return Container(
              color: _isHovered ? colors.surface2 : Colors.transparent,
              child: Stack(
                children: [
                  _bar(
                    left: center - _halfGap - barWidth,
                    width: barWidth,
                    height: scale.heightOf(widget.month.income),
                    color: colors.positive,
                  ),
                  _bar(
                    left: center + _halfGap,
                    width: barWidth,
                    height: scale.heightOf(widget.month.expense),
                    color: colors.orange,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _bar({
    required double left,
    required double width,
    required double height,
    required Color color,
  }) => Positioned(
    left: left,
    width: width,
    bottom: widget.scale.zeroPosition,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: _cornerRadius),
      ),
    ),
  );
}

/// A linha do resultado de cada mês, com um marcador redondo em cada ponto.
class _NetLinePainter extends CustomPainter {
  const _NetLinePainter({
    required this.nets,
    required this.scale,
    required this.lineColor,
    required this.markerFill,
  });

  final List<Money> nets;
  final _Scale scale;
  final Color lineColor;
  final Color markerFill;

  static const _strokeWidth = 2.0;
  static const _markerRadius = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final columnWidth = size.width / nets.length;
    final points = [
      for (final (index, net) in nets.indexed)
        Offset(
          columnWidth * (index + 0.5),
          size.height - scale.positionOf(net),
        ),
    ];
    final stroke = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeJoin = StrokeJoin.round;
    if (points.length > 1) {
      canvas.drawPoints(PointMode.polygon, points, stroke);
    }
    final fill = Paint()..color = markerFill;
    for (final point in points) {
      canvas
        ..drawCircle(point, _markerRadius, fill)
        ..drawCircle(point, _markerRadius, stroke);
    }
  }

  @override
  bool shouldRepaint(_NetLinePainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.markerFill != markerFill ||
      oldDelegate.scale.lowest != scale.lowest ||
      oldDelegate.scale.highest != scale.highest ||
      oldDelegate.nets.length != nets.length ||
      !_hasSameNets(oldDelegate.nets);

  bool _hasSameNets(List<Money> other) {
    for (var index = 0; index < nets.length; index++) {
      if (other[index] != nets[index]) return false;
    }
    return true;
  }
}
