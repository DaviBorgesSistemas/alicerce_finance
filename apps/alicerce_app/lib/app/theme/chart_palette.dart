import 'package:flutter/painting.dart';

/// Cores para distinguir séries de um gráfico (rosca da carteira), na ordem
/// de uso. É a paleta categórica validada da skill `dataviz` (separação
/// entre vizinhas ΔE ≥ 8 para daltonismo); as 7 primeiras valem em qualquer
/// gráfico de fatias, e o resto vira "Outros", em cinza.
///
/// A cor nunca vai sozinha: a legenda diz nome, valor e percentual.
abstract final class ChartPalette {
  static const categorical = [
    Color(0xFF257DE0), // azul
    Color(0xFFF47230), // laranja
    Color(0xFF00B894), // água
    Color(0xFFF2A600), // amarelo
    Color(0xFFEE7FAC), // magenta
    Color(0xFF008A17), // verde
    Color(0xFF6A4CE2), // violeta
  ];

  /// A cor da fatia na posição [rank] (0 = a maior).
  static Color colorOf(int rank) => categorical[rank % categorical.length];
}
