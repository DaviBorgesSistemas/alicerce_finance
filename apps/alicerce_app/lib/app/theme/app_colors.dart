import 'package:material_ui/material_ui.dart';

/// Cores do Alicerce, iguais aos tokens do protótipo
/// (`docs/prototipo/alicerce/css/styles.css`, bloco `:root`).
///
/// Nas telas, use `context.colors.<token>`; nunca `Color(0x...)` solto.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.faint,
    required this.line,
    required this.line2,
    required this.forest,
    required this.forest2,
    required this.forest3,
    required this.lime,
    required this.lime2,
    required this.limeSoft,
    required this.accentSoft,
    required this.positive,
    required this.negative,
    required this.warning,
    required this.amber,
    required this.orange,
    required this.blue,
    required this.cardChip,
  });

  static const light = AppColors(
    background: Color(0xFFEEF1EC),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF5F7F3),
    surface3: Color(0xFFEAEEE7),
    ink: Color(0xFF111C17),
    ink2: Color(0xFF39443E),
    muted: Color(0xFF6F7973),
    faint: Color(0xFFA3ABA6),
    line: Color(0xFFE4E8E1),
    line2: Color(0xFFD3D9D1),
    forest: Color(0xFF0E3A2D),
    forest2: Color(0xFF15493A),
    forest3: Color(0xFF1E5F4D),
    lime: Color(0xFFB4E04A),
    lime2: Color(0xFFCDEB82),
    limeSoft: Color(0xFFF0F8DC),
    accentSoft: Color(0xFFE4EEE8),
    positive: Color(0xFF23864A),
    negative: Color(0xFFC4473B),
    warning: Color(0xFFB7791F),
    amber: Color(0xFFDBA514),
    orange: Color(0xFFDF7F35),
    blue: Color(0xFF3772BD),
    cardChip: Color(0xE6FFDC8C),
  );

  /// Fundo da página.
  final Color background;

  /// Cartões e campos.
  final Color surface;
  final Color surface2;
  final Color surface3;

  /// Texto principal e secundário.
  final Color ink;
  final Color ink2;
  final Color muted;
  final Color faint;

  /// Bordas e divisórias.
  final Color line;
  final Color line2;

  /// Marca: verde-floresta (menu, botões principais) e lima (destaques).
  /// Lima não tem contraste para texto sobre branco: use só como fundo.
  final Color forest;
  final Color forest2;
  final Color forest3;
  final Color lime;
  final Color lime2;
  final Color limeSoft;
  final Color accentSoft;

  /// Semânticas: entrada, saída, atenção e cores de apoio dos gráficos.
  final Color positive;
  final Color negative;
  final Color warning;
  final Color amber;
  final Color orange;
  final Color blue;

  /// Chip dourado desenhado na miniatura do cartão de crédito.
  final Color cardChip;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => other ?? this;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
