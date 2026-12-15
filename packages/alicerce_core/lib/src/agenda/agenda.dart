import '../contas/card_statement.dart';
import '../contas/credit_card.dart';
import '../patrimonio/debt.dart';
import '../protecao/insurance_policy.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/stored_date.dart';
import 'agenda_event.dart';
import 'expected_transaction.dart';

/// Os compromissos da família por data: vencimentos e fechamentos das
/// faturas dos cartões, as parcelas das dívidas, as renovações de apólices e
/// os lançamentos previstos.
///
/// ```dart
/// final agenda = Agenda(
///   cards: cards,
///   statementTotals: totals,
///   expected: [...forecastDecember, ...forecastJanuary],
///   today: DateTime(2026, 12, 14),
/// );
/// final nextDays = agenda.upcoming(days: 30);
/// ```
final class Agenda {
  Agenda({
    required this.cards,
    required this.statementTotals,
    required this.expected,
    required DateTime today,
    this.debts = const [],
    this.policies = const [],
  }) : today = dateOnly(today);

  final List<CreditCard> cards;
  final List<StatementTotals> statementTotals;

  /// Previstos de todos os meses que a agenda pode mostrar.
  final List<ExpectedTransaction> expected;
  final DateTime today;

  /// Financiamentos e dívidas; só as que têm parcela e dia de vencimento
  /// ([Debt.isInAgenda]) aparecem.
  final List<Debt> debts;

  /// Apólices; só as que têm data de renovação ([InsurancePolicy.isInAgenda])
  /// aparecem.
  final List<InsurancePolicy> policies;

  /// Os eventos de [from] a [to] (inclusive), por data e, no mesmo dia, as
  /// maiores saídas primeiro. Previstos e parcelas com data antes de hoje
  /// ficam de fora: já deveriam ter acontecido e só aparecem em Lançamentos.
  ///
  /// Um previsto com o valor de uma parcela cadastrada também fica de fora:
  /// a parcela já aparece pela dívida.
  List<AgendaEvent> eventsBetween(DateTime from, DateTime to) {
    final first = dateOnly(from);
    final last = dateOnly(to);
    bool isInRange(DateTime date) =>
        !date.isBefore(first) && !date.isAfter(last);

    final events = <AgendaEvent>[
      ..._statementEvents(first, last).where((event) => isInRange(event.date)),
      ..._installmentEvents(first, last),
      ..._renewalEvents(first, last),
      for (final transaction in expected)
        if (isInRange(transaction.date) &&
            !transaction.date.isBefore(today) &&
            !_isInstallmentOfDebt(transaction.amount))
          ExpectedTransactionEvent(transaction),
    ];
    return events..sort(_byDateThenAmount);
  }

  /// Faturas que venceram e ainda têm valor a pagar, da mais antiga para a
  /// mais nova.
  List<StatementDueEvent> overdueStatements() {
    final cardsById = {for (final card in cards) card.id: card};
    final overdue = <StatementDueEvent>[];
    for (final totals in statementTotals) {
      final card = cardsById[totals.cardId];
      if (card == null) continue;
      final event = _dueEvent(card, totals);
      if (event.isOverdue) overdue.add(event);
    }
    return overdue..sort(_byDateThenAmount);
  }

  /// As faturas atrasadas e tudo o que acontece de hoje até [days] dias
  /// depois.
  List<AgendaEvent> upcoming({required int days}) => [
    ...overdueStatements(),
    ...eventsBetween(
      today,
      DateTime(today.year, today.month, today.day + days),
    ),
  ];

  /// O que ainda falta acontecer em [month]: de hoje (ou do primeiro dia,
  /// num mês futuro) até o fim dele; no mês atual, também as faturas
  /// atrasadas. Mês passado não tem nada pela frente.
  List<AgendaEvent> remainingIn(Month month) {
    final currentMonth = Month.of(today);
    if (month.isBefore(currentMonth)) return const [];
    if (month.isAfter(currentMonth)) {
      return eventsBetween(month.firstDay, month.lastDay);
    }
    return [...overdueStatements(), ...eventsBetween(today, month.lastDay)];
  }

  /// Tudo o que acontece de hoje até o fim de [month], com as faturas
  /// atrasadas: o que muda o saldo das contas até lá.
  List<AgendaEvent> untilEndOf(Month month) {
    if (month.isBefore(Month.of(today))) return const [];
    return [...overdueStatements(), ...eventsBetween(today, month.lastDay)];
  }

  /// Vencimentos com valor a pagar e fechamentos das faturas que podem cair
  /// entre [first] e [last]. A fatura de um mês fecha nele ou no anterior,
  /// então basta olhar do mês de [first] ao seguinte ao de [last].
  Iterable<AgendaEvent> _statementEvents(DateTime first, DateTime last) sync* {
    final totalsByKey = {
      for (final totals in statementTotals)
        (totals.cardId, totals.month): totals,
    };
    for (final card in cards) {
      final lastMonth = Month.of(last).next;
      for (
        var month = Month.of(first);
        !month.isAfter(lastMonth);
        month = month.next
      ) {
        final cycle = card.billingDays.cycleOf(month);
        yield StatementClosingEvent(card: card, cycle: cycle);
        final totals = totalsByKey[(card.id, month)];
        if (totals == null) continue;
        final due = _dueEvent(card, totals);
        if (due.statement.remaining.isPositive) yield due;
      }
    }
  }

  /// A parcela de cada dívida em cada mês entre [first] e [last], de hoje em
  /// diante. Em meses curtos, o dia 31 cai no último dia do mês.
  Iterable<DebtInstallmentEvent> _installmentEvents(
    DateTime first,
    DateTime last,
  ) sync* {
    for (final debt in debts.where((debt) => debt.isInAgenda)) {
      for (
        var month = Month.of(first);
        !month.isAfter(Month.of(last));
        month = month.next
      ) {
        final date = month.dayClampedToMonth(debt.dueDay!);
        if (date.isBefore(first) || date.isAfter(last)) continue;
        if (date.isBefore(today)) continue;
        yield DebtInstallmentEvent(debt: debt, date: date);
      }
    }
  }

  /// A renovação de cada apólice com data entre [first] e [last], de hoje em
  /// diante: a data é a da próxima renovação, que a família atualiza quando
  /// renova.
  Iterable<PolicyRenewalEvent> _renewalEvents(
    DateTime first,
    DateTime last,
  ) sync* {
    for (final policy in policies) {
      final date = policy.renewalDate;
      if (date == null || date.isBefore(today)) continue;
      if (date.isBefore(first) || date.isAfter(last)) continue;
      yield PolicyRenewalEvent(policy: policy, date: date);
    }
  }

  /// O valor de [amount] (saída) é o de uma parcela, com folga de 1%.
  bool _isInstallmentOfDebt(Money amount) {
    if (!amount.isNegative) return false;
    return debts.where((debt) => debt.isInAgenda).any((debt) {
      final tolerance = debt.installment.cents ~/ 100;
      return (amount.abs().cents - debt.installment.cents).abs() <=
          (tolerance < 1 ? 1 : tolerance);
    });
  }

  StatementDueEvent _dueEvent(CreditCard card, StatementTotals totals) =>
      StatementDueEvent(
        card: card,
        statement: CardStatement(
          cycle: card.billingDays.cycleOf(totals.month),
          charged: totals.charged,
          paid: totals.paid,
          today: today,
        ),
      );

  static int _byDateThenAmount(AgendaEvent a, AgendaEvent b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return (a.amount?.cents ?? 0).compareTo(b.amount?.cents ?? 0);
  }
}
