import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Marca do Alicerce: os degraus de um alicerce em lima, num quadrado com
/// borda (o mesmo desenho SVG do protótipo).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final lime = context.colors.lime;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: lime, width: 1.5),
      ),
      padding: EdgeInsets.all(size * 0.19),
      child: CustomPaint(painter: _StepsPainter(lime)),
    );
  }
}

/// Logotipo completo: marca + nome.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.nameColor = Colors.white});

  final Color nameColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(),
        const SizedBox(width: 10),
        Text(
          'Alicerce',
          style: AppTypography.sectionTitle().copyWith(
            fontSize: 19,
            color: nameColor,
          ),
        ),
      ],
    );
  }
}

/// Traços em coordenadas de 32 × 32, como no SVG do protótipo:
/// `M4 27h24 M6 27v-6h20v6 M10 21v-6h12v6 M14 15V9h4v6`.
class _StepsPainter extends CustomPainter {
  const _StepsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // O desenho ocupa x 4..28 e y 9..27 do SVG: centraliza nos dois eixos.
    final scale = size.width / 24;
    Offset point(double x, double y) =>
        Offset((x - 4) * scale, (y - 6) * scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(point(4, 27).dx, point(4, 27).dy)
      ..lineTo(point(28, 27).dx, point(28, 27).dy);
    for (final (left, right, top, bottom) in const [
      (6.0, 26.0, 21.0, 27.0),
      (10.0, 22.0, 15.0, 21.0),
      (14.0, 18.0, 9.0, 15.0),
    ]) {
      path
        ..moveTo(point(left, bottom).dx, point(left, bottom).dy)
        ..lineTo(point(left, top).dx, point(left, top).dy)
        ..lineTo(point(right, top).dx, point(right, top).dy)
        ..lineTo(point(right, bottom).dx, point(right, bottom).dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StepsPainter oldDelegate) => oldDelegate.color != color;
}
