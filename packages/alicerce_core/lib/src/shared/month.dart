/// Um mês do calendário, sem dia nem hora. Gravado como `AAAA-MM`.
///
/// Usado no plano (meta por mês), na fatura do cartão e nos filtros.
final class Month implements Comparable<Month> {
  Month(this.year, this.month) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'precisa estar entre 1 e 12');
    }
  }

  /// Mês em que a data cai.
  factory Month.of(DateTime date) => Month(date.year, date.month);

  /// Lê o formato do banco, `AAAA-MM`. Lança [FormatException] se inválido.
  factory Month.parse(String text) {
    final match = _storedFormat.firstMatch(text);
    final month = match == null ? 0 : int.parse(match.group(2)!);
    if (match == null || month < 1 || month > 12) {
      throw FormatException('Mês inválido', text);
    }
    return Month(int.parse(match.group(1)!), month);
  }

  static final _storedFormat = RegExp(r'^(\d{4})-(\d{2})$');

  final int year;

  /// 1 = janeiro, 12 = dezembro.
  final int month;

  /// Primeiro dia do mês.
  DateTime get firstDay => DateTime(year, month);

  /// Último dia do mês (28, 29, 30 ou 31).
  DateTime get lastDay => DateTime(year, month + 1, 0);

  int get dayCount => lastDay.day;

  /// [count] meses depois (ou antes, se negativo).
  Month plus(int count) {
    final monthsSinceYearZero = year * 12 + (month - 1) + count;
    return Month(monthsSinceYearZero ~/ 12, monthsSinceYearZero % 12 + 1);
  }

  Month get next => plus(1);
  Month get previous => plus(-1);

  /// Quantos meses separam este de [other] (positivo se [other] vem depois).
  int monthsUntil(Month other) =>
      (other.year * 12 + other.month) - (year * 12 + month);

  bool contains(DateTime date) => date.year == year && date.month == month;

  /// Dia [day] neste mês; se o mês for mais curto, usa o último dia.
  /// Ex.: fechamento dia 31 em fevereiro cai no dia 28 (ou 29).
  DateTime dayClampedToMonth(int day) =>
      DateTime(year, month, day > dayCount ? dayCount : day);

  bool isBefore(Month other) => compareTo(other) < 0;
  bool isAfter(Month other) => compareTo(other) > 0;

  @override
  int compareTo(Month other) =>
      year != other.year ? year - other.year : month - other.month;

  @override
  bool operator ==(Object other) =>
      other is Month && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  /// Formato do banco: `2026-12`.
  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
