import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

/// O círculo com o ícone no começo de uma linha de bem ou de dívida.
class SectionBubble extends StatelessWidget {
  const SectionBubble({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 19, color: colors.forest2),
    );
  }
}
