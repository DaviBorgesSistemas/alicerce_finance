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
  static final _plainAmount = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 2,
  );
  static final _monthYear = DateFormat("MMMM 'de' y", 'pt_BR');
  static final _shortDate = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final _dayAndMonth = DateFormat("d MMM", 'pt_BR');

  /// `R$ 1.234,56` e `-R$ 45,90`.
  static String money(Money value) =>
      _currency.format(value.cents / 100).replaceAll(' ', ' ');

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

  /// `dezembro de 2026`.
  static String month(Month month) => _monthYear.format(month.firstDay);

  /// `13/12/2026`.
  static String date(DateTime date) => _shortDate.format(date);

  /// `13 dez`.
  static String dayAndMonth(DateTime date) =>
      _dayAndMonth.format(date).replaceAll('.', '');
}
