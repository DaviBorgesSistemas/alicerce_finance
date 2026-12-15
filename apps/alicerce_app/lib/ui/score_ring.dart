import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';

/// Anel de uma nota de 0 a 100 (`UI.ring` do protótipo): arco de 270°
/// preenchido até a nota, com "N de 100" no meio. Quem usa escreve ao lado
/// o nome da faixa, porque a cor sozinha não basta.
///
/// [score] `null` = sem nota: anel vazio e "—".
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    required this.color,
    this.size = 76,
  });

  final int? score;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = this.score;
    return Semantics(
      label: score == null ? 'Sem nota' : 'Nota $score de 100',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            fraction: (score ?? 0) / 100,
            color: color,
            trackColor: colors.line,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                score?.toString() ?? '—',
                style: AppTypography.figure(
                  size: size * 0.29,
                ).copyWith(color: colors.ink, height: 1),
              ),
              Text(
                'de 100',
                style: AppTypography.small().copyWith(
                  color: colors.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.color,
    required this.trackColor,
  });

  static const _startRadians = 135 * pi / 180;
  static const _sweepRadians = 270 * pi / 180;

  final double fraction;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.078;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(size.width * 0.12);
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      arcRect,
      _startRadians,
      _sweepRadians,
      false,
      stroke(trackColor),
    );
    if (fraction <= 0) return;
    canvas.drawArc(
      arcRect,
      _startRadians,
      _sweepRadians * fraction.clamp(0, 1),
      false,
      stroke(color),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.trackColor != trackColor;
}
