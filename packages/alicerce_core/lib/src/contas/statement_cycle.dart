import '../shared/month.dart';

/// Dias de fechamento e de vencimento de um cartão (1 a 31).
///
/// Em meses mais curtos, o dia cai no último dia do mês: fechamento dia 31
/// em fevereiro é dia 28 (ou 29).
final class BillingDays {
  const BillingDays({required this.closingDay, required this.dueDay});

  final int closingDay;
  final int dueDay;

  /// Mês da fatura em que entra uma compra feita em [purchaseDate].
  ///
  /// A fatura recebe o nome do mês do **vencimento**, como nos bancos: com
  /// fechamento dia 5 e vencimento dia 15, uma compra de 10/12 entra na
  /// fatura de janeiro (fecha 05/01, vence 15/01). A compra feita no próprio
  /// dia do fechamento ainda entra na fatura que fecha naquele dia.
  Month statementMonthOf(DateTime purchaseDate) {
    final purchaseDay = _dateOnly(purchaseDate);
    final purchaseMonth = Month.of(purchaseDay);
    final closesThisMonth = !purchaseDay.isAfter(
      purchaseMonth.dayClampedToMonth(closingDay),
    );
    final closingMonth = closesThisMonth ? purchaseMonth : purchaseMonth.next;
    return _dueMonthFor(closingMonth);
  }

  /// O ciclo da fatura de [statementMonth]: de que dia a que dia valem as
  /// compras, quando fecha e quando vence.
  StatementCycle cycleOf(Month statementMonth) {
    final closingMonth = _closingMonthFor(statementMonth);
    final previousClosing = closingMonth.previous.dayClampedToMonth(closingDay);
    return StatementCycle(
      month: statementMonth,
      firstPurchaseDay: _nextDay(previousClosing),
      closingDate: closingMonth.dayClampedToMonth(closingDay),
      dueDate: statementMonth.dayClampedToMonth(dueDay),
    );
  }

  /// O ciclo em que entra uma compra feita em [purchaseDate].
  StatementCycle cycleContaining(DateTime purchaseDate) =>
      cycleOf(statementMonthOf(purchaseDate));

  @override
  bool operator ==(Object other) =>
      other is BillingDays &&
      other.closingDay == closingDay &&
      other.dueDay == dueDay;

  @override
  int get hashCode => Object.hash(closingDay, dueDay);

  /// Vencimento depois do fechamento no mesmo mês (fecha 5, vence 15): a
  /// fatura vence no mês em que fecha. Senão (fecha 25, vence 5), no seguinte.
  bool get _isDueInClosingMonth => dueDay > closingDay;

  Month _dueMonthFor(Month closingMonth) =>
      _isDueInClosingMonth ? closingMonth : closingMonth.next;

  Month _closingMonthFor(Month dueMonth) =>
      _isDueInClosingMonth ? dueMonth : dueMonth.previous;

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime _nextDay(DateTime date) =>
      DateTime(date.year, date.month, date.day + 1);
}

/// Uma fatura do cartão: as compras de [firstPurchaseDay] até [closingDate]
/// (inclusive), pagas em [dueDate].
final class StatementCycle {
  const StatementCycle({
    required this.month,
    required this.firstPurchaseDay,
    required this.closingDate,
    required this.dueDate,
  });

  /// Mês da fatura (o do vencimento). Gravado em `statement_month`.
  final Month month;
  final DateTime firstPurchaseDay;
  final DateTime closingDate;
  final DateTime dueDate;

  @override
  bool operator ==(Object other) =>
      other is StatementCycle &&
      other.month == month &&
      other.firstPurchaseDay == firstPurchaseDay &&
      other.closingDate == closingDate &&
      other.dueDate == dueDate;

  @override
  int get hashCode =>
      Object.hash(month, firstPurchaseDay, closingDate, dueDate);

  @override
  String toString() =>
      'StatementCycle($month: $firstPurchaseDay a $closingDate, '
      'vence $dueDate)';
}
