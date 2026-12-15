import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

/// Minigráfico de linha (`.spark` do protótipo): o desenho da tendência,
/// sem eixos nem números. Os valores ficam na tabela ao lado, então ele é
/// só decoração para leitores de tela.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.width = 90,
    this.height = 26,
  });

  final List<Money> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, height),
      painter: _SparklinePainter(values: values, color: color),
    ),
  );
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.color});

  final List<Money> values;
  final Color color;

  static const _strokeWidth = 2.0;

  /// Folga em cima e embaixo para a linha não ser cortada na borda.
  static const _verticalInset = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final cents = [for (final value in values) value.cents];
    final lowest = math.min(0, cents.reduce(math.min));
    final highest = math.max(1, cents.reduce(math.max));
    final drawableHeight = size.height - 2 * _verticalInset;

    Offset pointAt(int index) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final share = (cents[index] - lowest) / (highest - lowest);
      return Offset(x, size.height - _verticalInset - drawableHeight * share);
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var index = 1; index < values.length; index++) {
      path.lineTo(pointAt(index).dx, pointAt(index).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.color != color || !_sameValues(oldDelegate.values);

  bool _sameValues(List<Money> other) {
    if (other.length != values.length) return false;
    for (var index = 0; index < values.length; index++) {
      if (other[index] != values[index]) return false;
    }
    return true;
  }
}
