/// Uma cor que a família pode escolher para o selo de uma conta ou o chip
/// de um cartão. Gravada no banco como `#rrggbb`.
typedef Swatch = ({String hex, String name});

/// Cores para contas e cartões. Todas têm contraste AA (4,5:1 ou mais) com
/// texto branco, porque a sigla do banco aparece em branco sobre elas.
abstract final class SwatchPalette {
  static const defaultAccountHex = '#0e6b5c';
  static const defaultCardHex = '#3a3a3a';

  static const swatches = <Swatch>[
    (hex: '#0e6b5c', name: 'Verde-floresta'),
    (hex: '#00704a', name: 'Verde'),
    (hex: '#0a7a8a', name: 'Petróleo'),
    (hex: '#1f5fbf', name: 'Azul'),
    (hex: '#820ad1', name: 'Roxo'),
    (hex: '#5b0a96', name: 'Roxo-escuro'),
    (hex: '#a3195b', name: 'Vinho'),
    (hex: '#c4161c', name: 'Vermelho'),
    (hex: '#b84d00', name: 'Laranja'),
    (hex: '#8a6d00', name: 'Dourado'),
    (hex: '#6b4f2a', name: 'Marrom'),
    (hex: '#3a3a3a', name: 'Grafite'),
    (hex: '#1f1f1f', name: 'Preto'),
  ];
}
