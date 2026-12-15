import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';

/// Velocímetro de uma nota de 0 a 100 (`UI.gauge` do protótipo): um arco de
/// tracinhos, acesos até a nota na cor da faixa, com a nota no meio e o
/// nome da faixa numa pílula. A cor nunca vem sozinha: o nome da faixa e o
/// número dizem o mesmo.
///
/// [score] `null` = ainda sem nota: arco apagado e "—".
class ScoreGauge extends StatelessWidget {
  const ScoreGauge({
    super.key,
    required this.score,
    required this.caption,
    required this.zoneLabel,
    required this.zoneColor,
  });

  final int? score;

  /// Linha acima da nota ("Saúde financeira").
  final String caption;

  /// Nome da faixa ("Saudável") ou o que falta ("Sem nota").
  final String zoneLabel;
  final Color zoneColor;

  /// O desenho do protótipo é feito numa área de 300 × 270.
  static const _canvas = Size(300, 270);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = this.score;
    return Semantics(
      label: score == null
          ? '$caption: $zoneLabel'
          : '$caption: nota $score de 100, $zoneLabel',
      excludeSemantics: true,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: _canvas,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TicksPainter(
                    litTicks: score == null
                        ? 0
                        : (score / 100 * _TicksPainter.tickCount).round(),
                    litColor: zoneColor,
                    unlitColor: colors.line2,
                  ),
                ),
              ),
              Positioned(
                top: 112,
                child: Text(
                  caption,
                  style: AppTypography.small(
                    weight: FontWeight.w600,
                  ).copyWith(color: colors.muted),
                ),
              ),
              Positioned(
                top: 132,
                child: Text(
                  score?.toString() ?? '—',
                  style: AppTypography.figure(
                    size: 60,
                  ).copyWith(color: colors.ink, height: 1),
                ),
              ),
              Positioned(
                top: 200,
                child: Text(
                  'de 100',
                  style: AppTypography.small(
                    weight: FontWeight.w600,
                  ).copyWith(color: colors.muted),
                ),
              ),
              Positioned(
                top: 230,
                child: _ZonePill(label: zoneLabel, color: zoneColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZonePill extends StatelessWidget {
  const _ZonePill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        label,
        style: AppTypography.small(
          weight: FontWeight.w800,
        ).copyWith(color: darkenedForText(color, context.colors.ink)),
      ),
    );
  }
}

/// A cor da faixa escurecida até passar no contraste de texto sobre o fundo
/// claro (o protótipo mistura 70% da cor com preto).
Color darkenedForText(Color color, Color ink) => Color.lerp(color, ink, 0.45)!;

class _TicksPainter extends CustomPainter {
  _TicksPainter({
    required this.litTicks,
    required this.litColor,
    required this.unlitColor,
  });

  static const tickCount = 54;
  static const _center = Offset(150, 150);
  static const _innerRadius = 104.0;
  static const _outerRadius = 128.0;

  /// O arco começa embaixo à esquerda (135°) e dá 270° no sentido horário.
  static const _startDegrees = 135.0;
  static const _sweepDegrees = 270.0;

  final int litTicks;
  final Color litColor;
  final Color unlitColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < tickCount; index++) {
      final isLit = index < litTicks;
      final degrees = _startDegrees + _sweepDegrees * index / (tickCount - 1);
      final direction = Offset.fromDirection(degrees * pi / 180);
      // Os acesos começam um pouco mais para dentro, como no protótipo.
      final innerRadius = isLit ? _innerRadius - 4 : _innerRadius;
      canvas.drawLine(
        _center + direction * innerRadius,
        _center + direction * _outerRadius,
        Paint()
          ..color = isLit ? litColor : unlitColor
          ..strokeWidth = isLit ? 4.5 : 3.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TicksPainter old) =>
      old.litTicks != litTicks ||
      old.litColor != litColor ||
      old.unlitColor != unlitColor;
}
