import 'package:material_ui/material_ui.dart';

/// Converte a cor gravada no banco (`#rrggbb`) para [Color].
/// Texto fora do formato vira cinza, para a tela nunca quebrar.
Color colorFromHex(String hex) {
  final rgb = hex.length == 7
      ? int.tryParse(hex.substring(1), radix: 16)
      : null;
  return rgb == null ? Colors.grey : Color(0xFF000000 | rgb);
}

/// Branco ou quase preto, o que tiver mais contraste sobre [background].
/// Cores claras importadas do protótipo também ficam legíveis.
Color readableTextOn(Color background, {required Color dark}) =>
    background.computeLuminance() > 0.35 ? dark : Colors.white;
