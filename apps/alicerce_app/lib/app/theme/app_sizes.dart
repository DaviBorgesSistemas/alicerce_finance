import 'package:flutter/widgets.dart';

/// Medidas do protótipo: espaçamentos, raios e larguras fixas.
abstract final class AppSizes {
  /// Espaço base entre blocos (`--gap`).
  static const gap = 12.0;

  /// Espaço entre cartões de uma grade.
  static const gridGap = 16.0;

  /// Conteúdo não passa desta largura em telas grandes.
  static const contentMaxWidth = 1380.0;

  /// Raio dos cartões (`--radius`) e dos controles (`--radius-sm`).
  static const radius = 18.0;
  static const radiusSmall = 12.0;

  static const sidebarWidth = 240.0;
  static const sidebarCompactWidth = 76.0;

  /// Abaixo desta largura de janela é celular: barra inferior e gaveta.
  static const tabletBreakpoint = 768.0;

  /// Abaixo desta largura (e a partir de [tabletBreakpoint]) o menu lateral
  /// mostra só os ícones.
  static const desktopBreakpoint = 1280.0;

  /// Largura da gaveta de menu no celular (limitada a 84% da tela).
  static const drawerWidth = 288.0;

  /// Largura mínima do conteúdo para mostrar duas colunas lado a lado
  /// (ex.: contas e cartões); abaixo dela, uma coluna embaixo da outra.
  static const twoColumnsMinWidth = 820.0;

  /// Tamanho mínimo da janela (docs/arquitetura/01-visao-geral.md).
  static const minimumWindowSize = Size(1024, 680);

  /// Alvo de clique mínimo (acessibilidade).
  static const minimumTapTarget = 40.0;
}

/// Sombras do protótipo (`--shadow`, `--shadow-md`, `--shadow-lg`).
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0A111C17), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const raised = [
    BoxShadow(color: Color(0x12111C17), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const floating = [
    BoxShadow(color: Color(0x380E3A2D), blurRadius: 64, offset: Offset(0, 24)),
  ];
}
