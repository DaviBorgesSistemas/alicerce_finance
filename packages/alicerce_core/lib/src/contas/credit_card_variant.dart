/// A variante do cartão, mostrada abaixo do nome na lista (CON-07). É só uma
/// etiqueta: não muda limite, fatura nem nenhuma regra. O [code] é o texto
/// gravado no banco.
enum CreditCardVariant {
  platinum('platinum', 'Platinum'),
  gold('gold', 'Gold'),
  branded('branded', 'Bandeirado'),
  company('company', 'Company');

  const CreditCardVariant(this.code, this.label);

  final String code;
  final String label;

  /// A variante do [code] gravado; `null` (ou código desconhecido) = sem
  /// variante.
  static CreditCardVariant? fromCode(String? code) =>
      values.where((variant) => variant.code == code).firstOrNull;
}
