import 'package:material_ui/material_ui.dart';

/// Desenha as três curvas do simulador: duas áreas (patrimônio projetado e
/// principal investido) e a linha da aposentadoria ideal, sobre uma grade
/// suave. As posições já vêm em pixels, de cima para baixo.
class RetirementChartPainter extends CustomPainter {
  const RetirementChartPainter({
    required this.projected,
    required this.principal,
    required this.ideal,
    required this.baselineY,
    required this.gridYs,
    required this.gridColor,
    required this.projectedColor,
    required this.principalColor,
    required this.idealColor,
    required this.markerColor,
    this.retirementX,
  });

  final List<Offset> projected;
  final List<Offset> principal;
  final List<Offset> ideal;

  /// Altura do valor zero: as áreas vão até ela (valores negativos ficam
  /// abaixo dela).
  final double baselineY;
  final List<double> gridYs;

  /// Posição horizontal da idade de aposentadoria; `null` se ela está fora
  /// do intervalo mostrado.
  final double? retirementX;

  final Color gridColor;
  final Color projectedColor;
  final Color principalColor;
  final Color idealColor;
  final Color markerColor;

  static const _idealStrokeWidth = 2.4;
  static const _dashLength = 4.0;
  static const _dashGap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final y in gridYs) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas
      ..drawPath(_areaUnder(projected), Paint()..color = projectedColor)
      ..drawPath(_areaUnder(principal), Paint()..color = principalColor)
      ..drawPath(
        _lineThrough(ideal),
        Paint()
          ..color = idealColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = _idealStrokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    final retirementX = this.retirementX;
    if (retirementX != null) {
      _paintRetirementLine(canvas, retirementX, size.height);
    }
  }

  Path _lineThrough(List<Offset> positions) {
    final path = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (final position in positions.skip(1)) {
      path.lineTo(position.dx, position.dy);
    }
    return path;
  }

  Path _areaUnder(List<Offset> positions) => _lineThrough(positions)
    ..lineTo(positions.last.dx, baselineY)
    ..lineTo(positions.first.dx, baselineY)
    ..close();

  void _paintRetirementLine(Canvas canvas, double x, double height) {
    final paint = Paint()
      ..color = markerColor
      ..strokeWidth = 1.2;
    for (var y = 0.0; y < height; y += _dashLength + _dashGap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + _dashLength).clamp(0, height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(RetirementChartPainter old) =>
      old.projected != projected ||
      old.principal != principal ||
      old.ideal != ideal ||
      old.baselineY != baselineY ||
      old.retirementX != retirementX ||
      old.projectedColor != projectedColor;
}
