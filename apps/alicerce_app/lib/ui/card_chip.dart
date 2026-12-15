import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import 'hex_color.dart';

/// Miniatura do cartão de crédito (`.card-chip.lg` do protótipo): retângulo
/// na cor do cartão com o chip dourado.
class CardChip extends StatelessWidget {
  const CardChip({super.key, required this.colorHex});

  final String colorHex;

  static const _size = Size(50, 33);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: _size.width,
        height: _size.height,
        padding: const EdgeInsets.only(left: 6, top: 10),
        alignment: Alignment.topLeft,
        decoration: BoxDecoration(
          color: colorFromHex(colorHex),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Container(
          width: 11,
          height: 8,
          decoration: BoxDecoration(
            color: context.colors.cardChip,
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    );
  }
}
