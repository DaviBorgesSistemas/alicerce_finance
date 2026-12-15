import 'package:alicerce_core/alicerce_core.dart';

/// Se o mês da Agenda já passou, é o de hoje ou ainda vem.
enum MonthTense { past, current, future }

/// Um dia do calendário: o que foi lançado e o que vai acontecer.
final class AgendaDay {
  const AgendaDay({
    required this.date,
    required this.transactions,
    required this.events,
    required this.totals,
  });

  AgendaDay.empty(this.date)
    : transactions = const [],
      events = const [],
      totals = MonthSummary.empty;

  final DateTime date;
  final List<Transaction> transactions;
  final List<AgendaEvent> events;

  /// Entradas e saídas lançadas no dia, sem os neutros.
  final MonthSummary totals;

  bool get isEmpty => transactions.isEmpty && events.isEmpty;
}

/// Tudo o que a Agenda mostra de um mês, já calculado: os dias do
/// calendário, as entradas e saídas lançadas e, do mês atual em diante, o
/// que falta pagar e o saldo projetado.
final class AgendaMonth {
  factory AgendaMonth.build({
    required Month month,
    required List<Transaction> transactions,
    required Agenda agenda,
    required Map<String, Category> categoriesById,
    required Money accountsBalance,
  }) {
    final transactionsByDay = <DateTime, List<Transaction>>{};
    for (final transaction in transactions) {
      transactionsByDay
          .putIfAbsent(transaction.date, () => [])
          .add(transaction);
    }
    final eventsByDay = <DateTime, List<AgendaEvent>>{};
    for (final event in agenda.eventsBetween(month.firstDay, month.lastDay)) {
      eventsByDay.putIfAbsent(event.date, () => []).add(event);
    }
    final days = {
      for (final date in {...transactionsByDay.keys, ...eventsByDay.keys})
        date: AgendaDay(
          date: date,
          transactions: transactionsByDay[date] ?? const [],
          events: eventsByDay[date] ?? const [],
          totals: MonthSummary.of(
            transactionsByDay[date] ?? const [],
            categoriesById,
          ),
        ),
    };

    final tense = _tenseOf(month, agenda.today);
    return AgendaMonth._(
      month: month,
      tense: tense,
      summary: MonthSummary.of(transactions, categoriesById),
      days: days,
      remaining: tense == MonthTense.past
          ? null
          : CashOutlook.of(
              agenda.remainingIn(month),
              accountsBalance: accountsBalance,
            ),
      projectedBalance: tense == MonthTense.past
          ? null
          : CashOutlook.of(
              agenda.untilEndOf(month),
              accountsBalance: accountsBalance,
            ).projectedBalance,
    );
  }

  const AgendaMonth._({
    required this.month,
    required this.tense,
    required this.summary,
    required Map<DateTime, AgendaDay> days,
    required this.remaining,
    required this.projectedBalance,
  }) : _days = days;

  final Month month;
  final MonthTense tense;

  /// Entradas e saídas lançadas no mês.
  final MonthSummary summary;
  final Map<DateTime, AgendaDay> _days;

  /// O que ainda falta pagar e receber no mês; `null` num mês passado.
  final CashOutlook? remaining;

  /// Saldo das contas previsto para o fim do mês; `null` num mês passado.
  final Money? projectedBalance;

  AgendaDay dayOf(DateTime date) =>
      _days[dateOnly(date)] ?? AgendaDay.empty(dateOnly(date));

  static MonthTense _tenseOf(Month month, DateTime today) {
    final currentMonth = Month.of(today);
    if (month.isBefore(currentMonth)) return MonthTense.past;
    if (month.isAfter(currentMonth)) return MonthTense.future;
    return MonthTense.current;
  }
}
