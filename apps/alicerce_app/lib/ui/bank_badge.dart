import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import 'hex_color.dart';

/// Selo da conta (`.bank` do protótipo): quadrado colorido com a sigla do
/// banco ("NU").
class BankBadge extends StatelessWidget {
  const BankBadge({
    super.key,
    required this.colorHex,
    required this.initials,
    this.size = 34,
  });

  final String colorHex;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final background = colorFromHex(colorHex);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Text(
          initials,
          style: TextStyle(
            color: readableTextOn(background, dark: context.colors.ink),
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
            fontVariations: const [FontVariation.weight(800)],
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
