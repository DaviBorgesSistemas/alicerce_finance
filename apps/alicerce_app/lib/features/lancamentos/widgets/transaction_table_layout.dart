import 'package:flutter/widgets.dart';

/// Colunas da tabela de lançamentos. Em larguras menores ([isCompact]),
/// descrição e conta vão para uma segunda linha do estabelecimento, e as
/// tags saem (continuam no formulário e na busca). Em larguras de celular
/// ([isCards]) a tabela vira uma lista de cartões, sem cabeçalho nem
/// seleção em massa.
final class TransactionTableLayout {
  const TransactionTableLayout._({
    required this.isCompact,
    required this.isCards,
  });

  /// Abaixo desta largura de tabela, o layout compacto.
  static const compactBelowWidth = 980.0;

  /// Abaixo desta largura de tabela, a lista de cartões.
  static const cardsBelowWidth = 720.0;

  factory TransactionTableLayout.forWidth(double width) =>
      TransactionTableLayout._(
        isCompact: width < compactBelowWidth,
        isCards: width < cardsBelowWidth,
      );

  final bool isCompact;
  final bool isCards;

  static const checkboxWidth = 48.0;
  static const categoryWidth = 52.0;
  static const dateWidth = 100.0;
  static const amountWidth = 136.0;
  static const actionsWidth = 148.0;
  static const rowHeight = 60.0;
  static const horizontalPadding = EdgeInsets.symmetric(horizontal: 12);

  static const merchantFlex = 3;
  static const descriptionFlex = 3;
  static const meansFlex = 3;
  static const tagsFlex = 2;
}
