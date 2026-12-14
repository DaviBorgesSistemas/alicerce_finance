/// Texto preparado para busca: minúsculas, sem acentos e sem espaços
/// repetidos. Assim "alimentacao" acha "Alimentação" e "  pão " acha "Pão".
String normalizeForSearch(String text) {
  final lowerCase = text.toLowerCase().trim().replaceAll(_spaces, ' ');
  final buffer = StringBuffer();
  for (final character in lowerCase.split('')) {
    final index = _accented.indexOf(character);
    buffer.write(index == -1 ? character : _plain[index]);
  }
  return buffer.toString();
}

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _plain = 'aaaaaeeeeiiiiooooouuuuc';
final _spaces = RegExp(r'\s+');
