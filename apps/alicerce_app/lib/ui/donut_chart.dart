import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'format/formatters.dart';

/// Uma fatia da rosca: nome, valor e cor.
final class DonutSlice {
  const DonutSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final Money value;
  final Color color;
}

/// Rosca de composição (`UI.donut` do protótipo) com uma legenda ao lado ou
/// embaixo: cor, nome, valor e percentual de cada fatia, então a cor nunca
/// diz sozinha o que a fatia é. O resumo em texto serve aos leitores de
/// tela.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    required this.total,
    this.size = 160,
    this.thickness = 26,
  });

  final List<DonutSlice> slices;
  final Money total;
  final double size;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final summary = [
      for (final slice in slices)
        '${slice.label}: ${Formatters.money(slice.value)} '
            '(${_percentOf(slice)})',
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Semantics(
          label: 'Composição: $summary',
          excludeSemantics: true,
          child: Center(
            child: SizedBox.square(
              dimension: size,
              child: CustomPaint(
                painter: _DonutPainter(
                  slices: slices,
                  trackColor: colors.surface3,
                  thickness: thickness,
                ),
              ),
            ),
          ),
        ),
        for (final slice in slices)
          _LegendRow(slice: slice, percent: _percentOf(slice)),
      ],
    );
  }

  String _percentOf(DonutSlice slice) =>
      Formatters.percentPrecise(slice.value.cents / total.cents);
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.slice, required this.percent});

  final DonutSlice slice;
  final String percent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: 8,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: slice.color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Expanded(
          child: Text(
            slice.label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.small().copyWith(color: colors.ink2),
          ),
        ),
        Text(
          Formatters.money(slice.value),
          style: AppTypography.number(
            size: 12.5,
            weight: FontWeight.w700,
          ).copyWith(color: colors.ink),
        ),
        SizedBox(
          width: 52,
          child: Text(
            percent,
            textAlign: TextAlign.right,
            style: AppTypography.number(size: 12).copyWith(color: colors.muted),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.trackColor,
    required this.thickness,
  });

  final List<DonutSlice> slices;
  final Color trackColor;
  final double thickness;

  /// Espaço entre fatias, em radianos (cerca de 2 px num raio de 80).
  static const _gap = 0.025;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;

    canvas.drawArc(arcRect, 0, 2 * math.pi, false, paint..color = trackColor);

    final totalCents = slices.fold<int>(0, (sum, s) => sum + s.value.cents);
    if (totalCents == 0) return;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = 2 * math.pi * slice.value.cents / totalCents;
      final hasGap = slices.length > 1;
      canvas.drawArc(
        arcRect,
        start + (hasGap ? _gap / 2 : 0),
        math.max(0.001, sweep - (hasGap ? _gap : 0)),
        false,
        paint..color = slice.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.thickness != thickness ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.slices.length != slices.length ||
      !_sameSlices(oldDelegate.slices);

  bool _sameSlices(List<DonutSlice> other) {
    for (var index = 0; index < slices.length; index++) {
      if (other[index].value != slices[index].value ||
          other[index].color != slices[index].color) {
        return false;
      }
    }
    return true;
  }
}
