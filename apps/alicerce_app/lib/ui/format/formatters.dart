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
  static final _percentWithDecimal = NumberFormat.decimalPercentPattern(
    locale: 'pt_BR',
    decimalDigits: 1,
  );
  static final _monthYear = DateFormat("MMMM 'de' y", 'pt_BR');
  static final _monthName = DateFormat('MMMM', 'pt_BR');
  static final _shortDate = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final _dayAndMonth = DateFormat("d MMM", 'pt_BR');
  static final _weekdayAndDay = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');
  static final _shortWeekdayAndDate = DateFormat('EEE dd/MM', 'pt_BR');
  static final _monthAbbreviation = DateFormat('MMM', 'pt_BR');
  static final _plainRoundedAmount = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 0,
  );

  /// `R$ 1.234,56` e `-R$ 45,90`.
  static String money(Money value) =>
      _currency.format(value.cents / 100).replaceAll(' ', ' ');

  /// `R$ 1.235`, arredondado ao real, para rótulos de gráfico.
  static String moneyRounded(Money value) =>
      _roundedCurrency.format(value.cents / 100).replaceAll('\u00A0', ' ');

  static final _oneDecimal = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 1,
  );

  /// Valor curto para eixos de gráfico: `R$ 850`, `R$ 12,5 mil`, `R$ 1,2 mi`.
  /// Não serve para mostrar um valor exato: use [money].
  static String moneyCompact(Money value) {
    const thousand = 1000;
    const million = 1000000;
    final reais = value.cents.abs() / 100;
    final sign = value.isNegative ? _minusSign : '';
    if (reais >= million) {
      return '${sign}R\$ ${_trimmedDecimal(reais / million)} mi';
    }
    if (reais >= thousand) {
      return '${sign}R\$ ${_trimmedDecimal(reais / thousand)} mil';
    }
    return '${sign}R\$ ${reais.round()}';
  }

  /// `1,2` e, sem casa inútil, `2` (não `2,0`).
  static String _trimmedDecimal(double number) =>
      _oneDecimal.format(number).replaceFirst(RegExp(r',0$'), '');

  /// `1.235`, sem símbolo nem sinal, arredondado ao real: para os dias do
  /// calendário, onde não cabe mais.
  static String amountRounded(Money value) =>
      _plainRoundedAmount.format(value.cents.abs() / 100);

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

  /// Fração como porcentagem inteira: `0.725` → `73%`; negativa com o
  /// sinal de menos tipográfico, como no protótipo: `-0.08` → `−8%`.
  static String percent(double ratio) => _percent
      .format(ratio)
      .replaceAll('\u00A0', '')
      .replaceFirst('-', _minusSign);

  /// `12,5%`: uma casa decimal, para partes pequenas não virarem `0%`.
  static String percentPrecise(double ratio) =>
      _percentWithDecimal.format(ratio).replaceAll('\u00A0', '');

  static const _minusSign = '\u2212';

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

  /// `Segunda-feira, 14 de dezembro`.
  static String weekdayAndDay(DateTime date) {
    final text = _weekdayAndDay.format(date);
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  /// `seg 15/12`, para cabeçalhos de listas por dia.
  static String shortWeekdayAndDate(DateTime date) =>
      _shortWeekdayAndDate.format(date).replaceAll('.', '');

  /// `dez/26`, para colunas e eixos com meses de anos diferentes.
  static String monthShort(Month month) =>
      '${monthAbbreviation(month.firstDay)}/'
      '${(month.year % 100).toString().padLeft(2, '0')}';

  /// Variação com sinal, em porcentagem inteira: `+15%`, `−8%`; o que
  /// arredonda para zero fica `0%`, sem sinal.
  static String signedPercent(double ratio) {
    final zero = percent(0);
    final text = percent(ratio.abs());
    if (text == zero) return zero;
    return ratio.isNegative ? '$_minusSign$text' : '+$text';
  }

  /// `dez`, o mês abreviado sem ponto.
  static String monthAbbreviation(DateTime date) =>
      _monthAbbreviation.format(date).replaceAll('.', '');
}
