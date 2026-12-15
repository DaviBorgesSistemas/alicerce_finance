import 'package:material_ui/material_ui.dart';

/// Famílias de fonte: Manrope no texto, Sora nos números e títulos.
abstract final class AppFonts {
  static const text = 'Manrope';
  static const numbers = 'Sora';
}

/// Estilos de texto do protótipo.
///
/// As fontes são variáveis: o peso precisa ir também como [FontVariation],
/// senão o Flutter desenha sempre o peso padrão do arquivo.
abstract final class AppTypography {
  /// Texto comum (14 px, como o `body` do protótipo).
  static TextStyle body({FontWeight weight = FontWeight.w400}) =>
      _style(AppFonts.text, 14, weight, height: 1.5);

  static TextStyle small({FontWeight weight = FontWeight.w400}) =>
      _style(AppFonts.text, 12.5, weight, height: 1.4);

  /// Rótulo pequeno em caixa alta ("MENU", "GERAL").
  static TextStyle overline() =>
      _style(AppFonts.text, 10.5, FontWeight.w700, letterSpacing: 1.7);

  /// Título da página na barra superior.
  static TextStyle pageTitle() => _style(
    AppFonts.numbers,
    23,
    FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.8,
  );

  /// Título de seção dentro da página.
  static TextStyle sectionTitle() =>
      _style(AppFonts.numbers, 18, FontWeight.w600, letterSpacing: -0.5);

  /// Título de cartão.
  static TextStyle cardTitle() =>
      _style(AppFonts.text, 15, FontWeight.w700, letterSpacing: -0.15);

  /// Valores em destaque (KPIs).
  static TextStyle figure({double size = 26}) => _style(
    AppFonts.numbers,
    size,
    FontWeight.w600,
    letterSpacing: -0.03 * size,
    tabularFigures: true,
  );

  /// Números em tabelas e listas: algarismos de mesma largura, alinhados.
  static TextStyle number({
    double size = 14,
    FontWeight weight = FontWeight.w500,
  }) => _style(AppFonts.numbers, size, weight, tabularFigures: true);

  static TextStyle _style(
    String family,
    double size,
    FontWeight weight, {
    double? height,
    double? letterSpacing,
    bool tabularFigures = false,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    height: height,
    letterSpacing: letterSpacing,
    fontFeatures: tabularFigures ? const [FontFeature.tabularFigures()] : null,
  );
}
