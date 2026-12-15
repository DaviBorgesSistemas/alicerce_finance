import '../contas/card_statement.dart';
import '../contas/credit_card.dart';
import '../contas/statement_cycle.dart';
import '../lancamentos/payment_means.dart';
import '../patrimonio/debt.dart';
import '../protecao/insurance_policy.dart';
import '../shared/money.dart';
import 'expected_transaction.dart';

/// Algo que acontece num dia da agenda: um vencimento, um fechamento de
/// fatura, a parcela de uma dívida, a renovação de uma apólice ou um
/// lançamento previsto.
///
/// O prazo de projeto ainda não entra aqui.
sealed class AgendaEvent {
  const AgendaEvent();

  DateTime get date;

  /// Valor com sinal (saída negativa); `null` = só um aviso, sem dinheiro.
  Money? get amount;

  /// Se o dinheiro sai ou entra **nas contas**. Uma compra prevista no
  /// cartão não sai da conta no dia: entra na fatura, que é paga depois.
  bool get movesAccounts;

  /// Vencimento ou fechamento: aparece também no filtro "Só vencimentos".
  bool get isDeadline;
}

/// O dia de pagar uma fatura que ainda tem valor a pagar.
final class StatementDueEvent extends AgendaEvent {
  const StatementDueEvent({required this.card, required this.statement});

  final CreditCard card;
  final CardStatement statement;

  @override
  DateTime get date => statement.cycle.dueDate;

  @override
  Money get amount => -statement.remaining;

  @override
  bool get movesAccounts => true;

  @override
  bool get isDeadline => true;

  bool get isOverdue => statement.status == StatementStatus.overdue;
}

/// O dia em que a fatura fecha e para de receber compras.
final class StatementClosingEvent extends AgendaEvent {
  const StatementClosingEvent({required this.card, required this.cycle});

  final CreditCard card;
  final StatementCycle cycle;

  @override
  DateTime get date => cycle.closingDate;

  @override
  Money? get amount => null;

  @override
  bool get movesAccounts => false;

  @override
  bool get isDeadline => true;
}

/// O dia da parcela de um financiamento ou de uma dívida.
final class DebtInstallmentEvent extends AgendaEvent {
  const DebtInstallmentEvent({required this.debt, required this.date});

  final Debt debt;

  @override
  final DateTime date;

  @override
  Money get amount => -debt.installment;

  @override
  bool get movesAccounts => true;

  @override
  bool get isDeadline => true;
}

/// O dia em que uma apólice renova. É só um aviso: o prêmio já é pago por
/// onde a família paga hoje (lançamento ou recorrência).
final class PolicyRenewalEvent extends AgendaEvent {
  const PolicyRenewalEvent({required this.policy, required this.date});

  final InsurancePolicy policy;

  @override
  final DateTime date;

  @override
  Money? get amount => null;

  @override
  bool get movesAccounts => false;

  @override
  bool get isDeadline => true;
}

/// Uma recorrência dos meses anteriores que ainda não foi lançada.
final class ExpectedTransactionEvent extends AgendaEvent {
  const ExpectedTransactionEvent(this.expected);

  final ExpectedTransaction expected;

  @override
  DateTime get date => expected.date;

  @override
  Money get amount => expected.amount;

  @override
  bool get movesAccounts => expected.means is AccountMeans;

  @override
  bool get isDeadline => false;
}
