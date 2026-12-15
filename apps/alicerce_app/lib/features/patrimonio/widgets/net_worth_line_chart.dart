import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/chart_axis.dart';
import '../../../ui/format/formatters.dart';

/// Linha do patrimônio líquido mês a mês, com área sob a linha, eixo em
/// reais (o zero aparece quando algum mês fica negativo) e uma dica em cada
/// ponto. O resumo em texto fica a cargo de quem usa o gráfico.
class NetWorthLineChart extends StatelessWidget {
  const NetWorthLineChart({super.key, required this.points});

  /// Pelo menos dois, do mais antigo ao mais novo.
  final List<NetWorthSnapshot> points;

  static const _plotHeight = 200.0;
  static const _axisWidth = 80.0;
  static const _labelHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final values = points.map((point) => point.net).toList();
    final highest = values.reduce((a, b) => a > b ? a : b);
    final lowest = values.reduce((a, b) => a < b ? a : b);
    final ticks = axisTicks(
      highest.isNegative ? Money.zero : highest,
      lowest: lowest.isNegative ? lowest : Money.zero,
    );
    final scale = _Scale(bottom: ticks.first, top: ticks.last);
    final labelStyle = AppTypography.number(
      size: 11,
    ).copyWith(color: colors.muted);

    return ExcludeSemantics(
      child: SizedBox(
        height: _plotHeight + _labelHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _axisWidth,
              height: _plotHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final tick in ticks)
                    Positioned(
                      right: 8,
                      bottom: scale.heightOf(tick, _plotHeight) - 8,
                      child: Text(
                        Formatters.moneyRounded(tick),
                        style: labelStyle,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  Offset positionOf(int index) => Offset(
                    points.length == 1
                        ? width / 2
                        : width * index / (points.length - 1),
                    _plotHeight - scale.heightOf(values[index], _plotHeight),
                  );
                  return Column(
                    children: [
                      SizedBox(
                        height: _plotHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _LinePainter(
                                  positions: [
                                    for (var i = 0; i < points.length; i++)
                                      positionOf(i),
                                  ],
                                  gridHeights: [
                                    for (final tick in ticks)
                                      _plotHeight -
                                          scale.heightOf(tick, _plotHeight),
                                  ],
                                  gridColor: colors.line,
                                  lineColor: colors.forest3,
                                  areaColor: colors.lime.withValues(alpha: 0.3),
                                  zeroHeight:
                                      _plotHeight -
                                      scale.heightOf(Money.zero, _plotHeight),
                                ),
                              ),
                            ),
                            for (var i = 0; i < points.length; i++)
                              _PointMarker(
                                center: positionOf(i),
                                message:
                                    '${Formatters.month(points[i].month)}: '
                                    '${Formatters.money(points[i].net)}',
                                color: colors.forest3,
                                fill: colors.surface,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: _labelHeight,
                        child: Stack(
                          children: [
                            for (var i = 0; i < points.length; i++)
                              if (points.length <= 12 || i.isEven)
                                Positioned(
                                  left: positionOf(i).dx - 24,
                                  width: 48,
                                  top: 6,
                                  child: Text(
                                    Formatters.monthShort(points[i].month),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    style: labelStyle,
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Converte reais em altura no gráfico, de [bottom] (embaixo) a [top].
final class _Scale {
  const _Scale({required this.bottom, required this.top});

  final Money bottom;
  final Money top;

  double heightOf(Money value, double plotHeight) {
    final span = top.cents - bottom.cents;
    return span == 0 ? 0 : (value.cents - bottom.cents) / span * plotHeight;
  }
}

class _PointMarker extends StatelessWidget {
  const _PointMarker({
    required this.center,
    required this.message,
    required this.color,
    required this.fill,
  });

  final Offset center;
  final String message;
  final Color color;
  final Color fill;

  /// Área de toque maior que a bolinha, para a dica ser fácil de abrir.
  static const _hitSize = 28.0;

  @override
  Widget build(BuildContext context) => Positioned(
    left: center.dx - _hitSize / 2,
    top: center.dy - _hitSize / 2,
    child: Tooltip(
      message: message,
      child: SizedBox.square(
        dimension: _hitSize,
        child: Center(
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.positions,
    required this.gridHeights,
    required this.gridColor,
    required this.lineColor,
    required this.areaColor,
    required this.zeroHeight,
  });

  final List<Offset> positions;
  final List<double> gridHeights;
  final Color gridColor;
  final Color lineColor;
  final Color areaColor;

  /// Altura (de cima para baixo) da linha do zero: a área vai até ela.
  final double zeroHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final y in gridHeights) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final line = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (final position in positions.skip(1)) {
      line.lineTo(position.dx, position.dy);
    }
    final baseline = zeroHeight.clamp(0.0, size.height);
    final area = Path.from(line)
      ..lineTo(positions.last.dx, baseline)
      ..lineTo(positions.first.dx, baseline)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = areaColor)
      ..drawPath(
        line,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.positions != positions || old.lineColor != lineColor;
}
