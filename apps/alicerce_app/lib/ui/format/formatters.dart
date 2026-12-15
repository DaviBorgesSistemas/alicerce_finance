import 'package:alicerce_core/alicerce_core.dart';
import 'package:intl/intl.dart';

/// Formatação central de valores e datas em português do Brasil.
/// As telas nunca montam "R$" ou datas à mão.
abstract final class Formatters {
  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );
  static final _roundedCurrency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 0,
  );
  static final _plainAmount = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 2,
  );
  static final _percent = NumberFormat.percentPattern('pt_BR');
  static final _monthYear = DateFormat("MMMM 'de' y", 'pt_BR');
  static final _monthName = DateFormat('MMMM', 'pt_BR');
  static final _shortDate = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final _dayAndMonth = DateFormat("d MMM", 'pt_BR');

  /// `R$ 1.234,56` e `-R$ 45,90`.
  static String money(Money value) =>
      _currency.format(value.cents / 100).replaceAll(' ', ' ');

  /// `R$ 1.235`, arredondado ao real, para rótulos de gráfico.
  static String moneyRounded(Money value) =>
      _roundedCurrency.format(value.cents / 100).replaceAll('\u00A0', ' ');

  /// `1.234,56`, sem símbolo, para campos de digitação.
  static String amount(Money value) => _plainAmount.format(value.cents / 100);

  /// Partes do valor para o desenho do protótipo (R$ pequeno, centavos
  /// menores): `(sign: '-', reais: '1.234', cents: '56')`.
  static ({String sign, String reais, String cents}) moneyParts(Money value) {
    final text = _plainAmount.format(value.cents.abs() / 100);
    final comma = text.lastIndexOf(',');
    return (
      sign: value.isNegative ? '-' : '',
      reais: text.substring(0, comma),
      cents: text.substring(comma + 1),
    );
  }

  /// Fração como porcentagem inteira: `0.725` → `73%`.
  static String percent(double ratio) =>
      _percent.format(ratio).replaceAll('\u00A0', '');

  /// `dezembro de 2026`.
  static String month(Month month) => _monthYear.format(month.firstDay);

  /// `Dezembro de 2026`, para títulos.
  static String monthTitle(Month month) {
    final text = Formatters.month(month);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  /// `dezembro`, sem o ano.
  static String monthName(Month month) => _monthName.format(month.firstDay);

  /// `setembro a novembro de 2026`; atravessando o ano,
  /// `novembro de 2026 a janeiro de 2027`.
  static String monthRange(Month from, Month to) => from.year == to.year
      ? '${monthName(from)} a ${month(to)}'
      : '${month(from)} a ${month(to)}';

  /// Quantidade com o substantivo concordando: `1 lançamento`,
  /// `3 lançamentos`.
  static String count(int count, String singular, String plural) =>
      '$count ${count == 1 ? singular : plural}';

  /// `13/12/2026`.
  static String date(DateTime date) => _shortDate.format(date);

  /// Lê a data digitada como `13/12/2026` (dia e mês com um ou dois
  /// dígitos). Devolve `null` se o texto não for uma data que existe.
  static DateTime? tryParseDate(String text) {
    final match = _typedDate.firstMatch(text.trim());
    if (match == null) return null;
    final [day, month, year] = [
      for (final group in [1, 2, 3]) int.parse(match.group(group)!),
    ];
    final date = DateTime(year, month, day);
    final exists = date.day == day && date.month == month && date.year == year;
    return exists ? date : null;
  }

  static final _typedDate = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');

  /// `13 dez`.
  static String dayAndMonth(DateTime date) =>
      _dayAndMonth.format(date).replaceAll('.', '');
}
