import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/chart_axis.dart';
import '../../../ui/format/formatters.dart';
import 'retirement_chart_painter.dart';

/// Patrimônio por idade: total projetado e principal investido (áreas) e a
/// aposentadoria ideal (linha), com a idade de aposentadoria marcada. Cada
/// idade tem uma dica com os três valores; o resumo em texto fica a cargo de
/// quem usa o gráfico.
class RetirementChart extends StatelessWidget {
  const RetirementChart({
    super.key,
    required this.points,
    required this.retireAge,
    this.showNegatives = false,
  });

  /// Pelo menos dois, da menor idade para a maior.
  final List<RetirementPoint> points;
  final int retireAge;

  /// Mostra o patrimônio abaixo de zero depois do esgotamento (FUT-07); sem
  /// isso, ele para em zero.
  final bool showNegatives;

  static const plotHeight = 260.0;
  static const _axisWidth = 72.0;
  static const _labelHeight = 24.0;
  static const _topPadding = 8.0;
  static const _maxAgeLabels = 9;
  static const _markerRadius = 5.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ticks = axisTicks(_highestValue, lowest: _lowestValue);
    final top = ticks.last.cents;
    final bottom = ticks.first.cents;
    // O topo do gráfico fica um pouco abaixo do alto da caixa para o rótulo
    // da aposentadoria não cobrir a curva.
    const drawHeight = plotHeight - _topPadding;
    double yOf(Money value) =>
        plotHeight - (value.cents - bottom) / (top - bottom) * drawHeight;
    final labelStyle = AppTypography.number(
      size: 11,
    ).copyWith(color: colors.muted);

    return ExcludeSemantics(
      child: SizedBox(
        height: plotHeight + _labelHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _axisWidth,
              height: plotHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final tick in ticks)
                    Positioned(
                      right: 8,
                      top: yOf(tick) - 8,
                      child: Text(
                        Formatters.moneyCompact(tick),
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
                  final firstAge = points.first.age;
                  final lastAge = points.last.age;
                  double xOf(int age) =>
                      width * (age - firstAge) / (lastAge - firstAge);
                  List<Offset> curve(Money Function(RetirementPoint) value) => [
                    for (final point in points)
                      Offset(xOf(point.age), yOf(value(point))),
                  ];
                  final projectedOf = _projectedOf;
                  final principalOf = _principalOf;
                  final idealOf = _idealOf;
                  final retirement = _pointAt(retireAge);
                  return Column(
                    children: [
                      SizedBox(
                        height: plotHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: RetirementChartPainter(
                                  projected: curve(projectedOf),
                                  principal: curve(principalOf),
                                  ideal: curve(idealOf),
                                  baselineY: yOf(Money.zero),
                                  gridYs: [for (final tick in ticks) yOf(tick)],
                                  retirementX: retirement == null
                                      ? null
                                      : xOf(retirement.age),
                                  gridColor: colors.line,
                                  projectedColor: colors.lime.withValues(
                                    alpha: 0.45,
                                  ),
                                  principalColor: colors.forest3.withValues(
                                    alpha: 0.55,
                                  ),
                                  idealColor: colors.orange,
                                  markerColor: colors.ink.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                            ),
                            for (final point in points)
                              _AgeTooltipStrip(
                                centerX: xOf(point.age),
                                stripWidth: width / (points.length - 1),
                                message: _tooltipOf(point),
                              ),
                            if (retirement != null)
                              _RetirementMarker(
                                point: retirement,
                                x: xOf(retirement.age),
                                y: yOf(projectedOf(retirement)),
                                plotWidth: width,
                                radius: _markerRadius,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: _labelHeight,
                        child: Stack(
                          children: [
                            for (final age in _labelledAges)
                              Positioned(
                                left: xOf(age) - 20,
                                width: 40,
                                top: 6,
                                child: Text(
                                  '$age',
                                  textAlign: TextAlign.center,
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

  Money _projectedOf(RetirementPoint point) =>
      showNegatives ? point.projectedSigned : point.projected;

  Money _principalOf(RetirementPoint point) =>
      showNegatives ? point.principalSigned : point.principal;

  Money _idealOf(RetirementPoint point) =>
      showNegatives ? point.idealSigned : point.ideal;

  Iterable<int> get _shownCents => points.expand(
    (point) => [
      _projectedOf(point).cents,
      _principalOf(point).cents,
      _idealOf(point).cents,
    ],
  );

  /// Pelo menos R$ 0,01, para o eixo nunca ter altura zero.
  Money get _highestValue =>
      Money.fromCents(math.max(1, _shownCents.reduce(math.max)));

  /// O menor valor mostrado; zero quando não há negativos a mostrar.
  Money get _lowestValue =>
      Money.fromCents(math.min(0, _shownCents.reduce(math.min)));

  RetirementPoint? _pointAt(int age) {
    for (final point in points) {
      if (point.age == age) return point;
    }
    return null;
  }

  /// No máximo nove idades no eixo, de passo redondo, para não se sobrepor.
  Iterable<int> get _labelledAges sync* {
    final step = math.max(
      1,
      ((points.last.age - points.first.age) / _maxAgeLabels).ceil(),
    );
    for (var age = points.first.age; age <= points.last.age; age += step) {
      yield age;
    }
  }

  String _tooltipOf(RetirementPoint point) =>
      'Aos ${point.age} anos\n'
      'Patrimônio projetado: ${Formatters.money(_projectedOf(point))}\n'
      'Principal investido: ${Formatters.money(_principalOf(point))}\n'
      'Aposentadoria ideal: ${Formatters.money(_idealOf(point))}';
}

/// Faixa vertical invisível de uma idade: a dica abre em qualquer altura do
/// gráfico, sem exigir pontaria na linha.
class _AgeTooltipStrip extends StatelessWidget {
  const _AgeTooltipStrip({
    required this.centerX,
    required this.stripWidth,
    required this.message,
  });

  final double centerX;
  final double stripWidth;
  final String message;

  @override
  Widget build(BuildContext context) => Positioned(
    left: centerX - stripWidth / 2,
    width: stripWidth,
    top: 0,
    bottom: 0,
    child: Tooltip(message: message, child: const SizedBox.expand()),
  );
}

/// Bolinha no patrimônio projetado da idade de aposentadoria e o rótulo
/// "Aposentadoria (65)", que troca de lado perto da borda direita.
class _RetirementMarker extends StatelessWidget {
  const _RetirementMarker({
    required this.point,
    required this.x,
    required this.y,
    required this.plotWidth,
    required this.radius,
  });

  final RetirementPoint point;
  final double x;
  final double y;
  final double plotWidth;
  final double radius;

  static const _labelWidth = 150.0;
  static const _labelGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fitsOnRight = x + _labelGap + _labelWidth <= plotWidth;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: x - radius,
            top: y - radius,
            child: Container(
              width: radius * 2,
              height: radius * 2,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.ink, width: 2),
              ),
            ),
          ),
          Positioned(
            left: fitsOnRight ? x + _labelGap : x - _labelGap - _labelWidth,
            width: _labelWidth,
            top: 0,
            child: Column(
              crossAxisAlignment: fitsOnRight
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                Text(
                  'Aposentadoria (${point.age})',
                  style: AppTypography.small(
                    weight: FontWeight.w600,
                  ).copyWith(color: colors.ink2),
                ),
                Text(
                  Formatters.moneyCompact(point.projected),
                  style: AppTypography.number(
                    size: 11,
                  ).copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
