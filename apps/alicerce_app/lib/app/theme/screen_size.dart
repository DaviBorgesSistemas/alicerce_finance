import 'package:flutter/widgets.dart';

import 'app_sizes.dart';

/// Faixas de largura da janela, como no protótipo:
///
/// | Faixa | Largura | Menu |
/// |---|---|---|
/// | [mobile] | abaixo de 768 | barra inferior e gaveta |
/// | [tablet] | 768 a 1279 | trilho só com ícones |
/// | [desktop] | 1280 ou mais | menu lateral completo |
enum ScreenSize {
  mobile,
  tablet,
  desktop;

  static ScreenSize ofWidth(double width) {
    if (width < AppSizes.tabletBreakpoint) return mobile;
    if (width < AppSizes.desktopBreakpoint) return tablet;
    return desktop;
  }

  /// A faixa da janela em que o widget está.
  static ScreenSize of(BuildContext context) =>
      ofWidth(MediaQuery.sizeOf(context).width);

  bool get isMobile => this == mobile;
  bool get isDesktop => this == desktop;

  /// Margem lateral do conteúdo e da barra superior.
  double get pagePadding => switch (this) {
    mobile => 16,
    tablet => 24,
    desktop => 32,
  };
}

extension ScreenSizeContext on BuildContext {
  ScreenSize get screenSize => ScreenSize.of(this);

  /// Margem lateral do conteúdo na faixa de largura atual.
  double get pagePadding => screenSize.pagePadding;
}
