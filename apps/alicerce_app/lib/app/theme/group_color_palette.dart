import 'swatch_palette.dart';

/// Cores oferecidas para uma classificação.
///
/// As oito primeiras são a paleta categórica validada da skill `dataviz` (a
/// mesma das classificações padrão): vizinhas no gráfico do Plano ficam
/// distinguíveis para quem tem daltonismo. As duas últimas são o verde-lima
/// da renda e o cinza das classificações neutras. Escolher fora dessa paleta
/// é possível (um backup pode trazer outra cor), mas não é oferecido.
abstract final class GroupColorPalette {
  static const defaultHex = '#257de0';

  static const swatches = <Swatch>[
    (hex: '#257de0', name: 'Azul'),
    (hex: '#f47230', name: 'Laranja'),
    (hex: '#00b894', name: 'Água'),
    (hex: '#f2a600', name: 'Amarelo'),
    (hex: '#ee7fac', name: 'Rosa'),
    (hex: '#008a17', name: 'Verde'),
    (hex: '#6a4ce2', name: 'Violeta'),
    (hex: '#ec4647', name: 'Vermelho'),
    (hex: '#8cc63f', name: 'Lima'),
    (hex: '#9aa39e', name: 'Cinza'),
  ];
}
