import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Uma tecla desenhada como no protótipo (`<kbd>`): "Ctrl", "K", "Esc".
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.all(color: colors.line2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.small(
          weight: FontWeight.w700,
        ).copyWith(fontSize: 12, color: colors.muted),
      ),
    );
  }
}
