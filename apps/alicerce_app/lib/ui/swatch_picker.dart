import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';
import '../app/theme/swatch_palette.dart';
import 'hex_color.dart';

/// Escolha da cor de uma conta ou cartão entre as da [SwatchPalette].
///
/// Uma cor fora da paleta (ex.: importada do protótipo) aparece como a
/// primeira opção, para não se perder ao editar.
class SwatchPicker extends StatelessWidget {
  const SwatchPicker({
    super.key,
    required this.label,
    required this.selectedHex,
    required this.onSelected,
    this.enabled = true,
    this.swatches = SwatchPalette.swatches,
  });

  final String label;
  final String selectedHex;
  final ValueChanged<String> onSelected;
  final bool enabled;

  /// As cores oferecidas; por padrão, as de contas e cartões.
  final List<Swatch> swatches;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isInPalette = swatches.any((swatch) => swatch.hex == selectedHex);
    final options = [
      if (!isInPalette) (hex: selectedHex, name: 'Cor atual'),
      ...swatches,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(label, style: AppTypography.small().copyWith(color: colors.ink2)),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final swatch in options)
              _SwatchButton(
                swatch: swatch,
                isSelected: swatch.hex == selectedHex,
                onPressed: enabled ? () => onSelected(swatch.hex) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _SwatchButton extends StatelessWidget {
  const _SwatchButton({
    required this.swatch,
    required this.isSelected,
    required this.onPressed,
  });

  final Swatch swatch;
  final bool isSelected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = colorFromHex(swatch.hex);
    return Semantics(
      selected: isSelected,
      child: IconButton(
        tooltip: swatch.name,
        onPressed: onPressed,
        constraints: const BoxConstraints.tightFor(
          width: AppSizes.minimumTapTarget,
          height: AppSizes.minimumTapTarget,
        ),
        padding: EdgeInsets.zero,
        icon: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: isSelected ? Border.all(color: colors.ink, width: 2) : null,
          ),
          child: isSelected
              ? Icon(
                  LucideIcons.check,
                  size: 16,
                  color: readableTextOn(color, dark: colors.ink),
                )
              : null,
        ),
      ),
    );
  }
}
