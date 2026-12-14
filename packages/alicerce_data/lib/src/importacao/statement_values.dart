import 'package:alicerce_core/alicerce_core.dart';

/// Lê um valor escrito como os bancos escrevem: `1.234,56`, `-25,00`,
/// `25.00`, `R$ 1,234.56`, `(25,00)`. Devolve `null` se o texto não for um
/// valor ou tiver mais de duas casas decimais.
///
/// O último `,` ou `.` é o separador decimal quando vem seguido de 1 ou 2
/// dígitos; com 3 dígitos (`1.234`) é separador de milhar.
Money? parseStatementAmount(String text) {
  var rest = text
      .replaceAll('R\$', '')
      .replaceAll(RegExp(r'[\s ]'), '')
      .replaceAll('−', '-');
  var isNegative = false;
  if (rest.startsWith('(') && rest.endsWith(')')) {
    isNegative = true;
    rest = rest.substring(1, rest.length - 1);
  }
  if (rest.startsWith('-')) {
    isNegative = !isNegative;
    rest = rest.substring(1);
  } else if (rest.startsWith('+')) {
    rest = rest.substring(1);
  }
  if (!_digitsAndSeparators.hasMatch(rest)) return null;

  final lastSeparator = _lastIndexOfSeparator(rest);
  var integerPart = rest;
  var decimalPart = '';
  if (lastSeparator != -1) {
    final digitsAfter = rest.length - lastSeparator - 1;
    if (digitsAfter == 3) {
      integerPart = rest; // só milhares
    } else if (digitsAfter == 1 || digitsAfter == 2) {
      integerPart = rest.substring(0, lastSeparator);
      decimalPart = rest.substring(lastSeparator + 1);
    } else {
      return null;
    }
  }
  final integerDigits = integerPart.replaceAll(RegExp(r'[.,]'), '');
  if (integerDigits.isEmpty) return null;
  final cents =
      int.parse(integerDigits) * 100 + int.parse(decimalPart.padRight(2, '0'));
  return Money.fromCents(isNegative ? -cents : cents);
}

/// Lê uma data do extrato: `05/12/2026`, `05-12-2026`, `2026-12-05`, com ou
/// sem hora depois. Dia antes do mês, como no Brasil. Devolve `null` se não
/// for uma data que existe.
DateTime? parseStatementDate(String text) {
  final trimmed = text.trim();
  final dayFirst = _dayFirstDate.firstMatch(trimmed);
  if (dayFirst != null) {
    return _validDate(
      int.parse(dayFirst.group(3)!),
      int.parse(dayFirst.group(2)!),
      int.parse(dayFirst.group(1)!),
    );
  }
  final yearFirst = _yearFirstDate.firstMatch(trimmed);
  if (yearFirst != null) {
    return _validDate(
      int.parse(yearFirst.group(1)!),
      int.parse(yearFirst.group(2)!),
      int.parse(yearFirst.group(3)!),
    );
  }
  return null;
}

/// Tira espaços repetidos e das pontas: o texto do banco costuma vir
/// preenchido com espaços.
String tidyStatementText(String text) =>
    text.trim().replaceAll(RegExp(r'\s+'), ' ');

DateTime? _validDate(int year, int month, int day) {
  final date = DateTime(year, month, day);
  final exists = date.year == year && date.month == month && date.day == day;
  return exists ? date : null;
}

int _lastIndexOfSeparator(String text) {
  final comma = text.lastIndexOf(',');
  final dot = text.lastIndexOf('.');
  return comma > dot ? comma : dot;
}

final _digitsAndSeparators = RegExp(r'^[\d.,]+$');
final _dayFirstDate = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})(?!\d)');
final _yearFirstDate = RegExp(r'^(\d{4})[/.-](\d{1,2})[/.-](\d{1,2})(?!\d)');
