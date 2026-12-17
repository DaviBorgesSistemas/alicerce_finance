import '../contas/statement_cycle.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'statement_entry.dart';

/// O que o arquivo de um cartão diz sobre a fatura: de que dia a que dia ela
/// vai e quanto falta pagar.
final class StatementFilePeriod {
  const StatementFilePeriod({
    required this.firstDay,
    required this.lastDay,
    this.balanceDue,
    this.dueMonth,
  });

  final DateTime firstDay;
  final DateTime lastDay;

  /// Quanto falta pagar, positivo; `null` se o arquivo não traz.
  final Money? balanceDue;

  /// O mês do vencimento, quando o arquivo o informa no lugar do período.
  /// Então [firstDay] e [lastDay] são só o primeiro e o último lançamento.
  final Month? dueMonth;

  /// O mês da fatura que o arquivo cobre; `null` se o período não é o de uma
  /// fatura (ex.: "últimos 90 dias").
  ///
  /// Os bancos discordam sobre a compra do dia do fechamento: ela pode abrir a
  /// fatura seguinte ou fechar a atual. Por isso aceita um dia de diferença.
  Month? statementMonthFor(BillingDays billingDays) {
    final dueMonth = this.dueMonth;
    if (dueMonth != null) {
      return _fitsIn(billingDays.cycleOf(dueMonth)) ? dueMonth : null;
    }
    final cycle = billingDays.cycleContaining(lastDay);
    final startsWithCycle =
        firstDay == cycle.firstPurchaseDay ||
        firstDay == _previousDay(cycle.firstPurchaseDay);
    final endsWithCycle =
        lastDay == cycle.closingDate ||
        lastDay == _previousDay(cycle.closingDate);
    return startsWithCycle && endsWithCycle ? cycle.month : null;
  }

  /// Os lançamentos cabem na fatura [cycle], contando o dia do fechamento
  /// anterior.
  bool _fitsIn(StatementCycle cycle) =>
      !firstDay.isBefore(_previousDay(cycle.firstPurchaseDay)) &&
      !lastDay.isAfter(cycle.closingDate);

  static DateTime _previousDay(DateTime date) =>
      DateTime(date.year, date.month, date.day - 1);
}

/// Em que fatura um lançamento do extrato entra e se ele é compra (ou
/// estorno) ou pagamento.
final class CardStatementPlacement {
  const CardStatementPlacement({required this.month, required this.isPayment});

  final Month month;
  final bool isPayment;
}

/// Põe cada lançamento do extrato de um cartão na fatura certa, na ordem de
/// [entries].
///
/// Se [period] cobre uma fatura, vale o que o banco diz: as compras são dela.
/// Senão, a fatura sai da data e de [billingDays].
///
/// O pagamento quita a fatura que já tinha fechado. A exceção é o pagamento
/// que o banco já descontou da fatura do arquivo, descoberto pelo saldo.
List<CardStatementPlacement> placeOnCardStatements(
  List<StatementEntry> entries, {
  required BillingDays billingDays,
  StatementFilePeriod? period,
}) {
  final fileMonth = period?.statementMonthFor(billingDays);
  final earlyPayments = fileMonth == null
      ? const <StatementEntry>{}
      : _paymentsDeductedFrom(entries, period?.balanceDue);

  CardStatementPlacement placementOf(StatementEntry entry) {
    final month = fileMonth ?? billingDays.statementMonthOf(entry.date);
    final isPayment = _isCardPayment(entry);
    final paysClosedStatement = isPayment && !earlyPayments.contains(entry);
    return CardStatementPlacement(
      month: paysClosedStatement ? month.previous : month,
      isPayment: isPayment,
    );
  }

  return [for (final entry in entries) placementOf(entry)];
}

final _paymentDescription = RegExp(
  r'^(pagamento|pagto|pgto)\b.*\b(recebido|efetuado|fatura|debito)\b',
);

/// Crédito que é o pagamento da fatura, não o estorno de uma compra.
bool _isCardPayment(StatementEntry entry) =>
    entry.amount.isPositive &&
    _paymentDescription.hasMatch(normalizeForSearch(entry.description));

/// Acima disto não vale a pena testar todas as combinações de pagamentos.
const _maxPaymentsToCombine = 12;

/// Os pagamentos que explicam a diferença entre as compras e o saldo do
/// arquivo. Vazio se não há saldo ou se nenhuma combinação fecha a conta.
///
/// Exemplo: R$ 1.347,19 em compras e saldo de R$ 1.309,19 mostram que o
/// pagamento de R$ 38,00 já foi descontado desta fatura.
Set<StatementEntry> _paymentsDeductedFrom(
  List<StatementEntry> entries,
  Money? balanceDue,
) {
  if (balanceDue == null) return const {};
  final payments = entries.where(_isCardPayment).toList();
  if (payments.length > _maxPaymentsToCombine) return const {};
  final charged = -Money.sum(
    entries.where((entry) => !_isCardPayment(entry)).map((e) => e.amount),
  );
  final deducted = charged - balanceDue;

  // Cada bit de `combination` diz se o pagamento daquela posição entra.
  for (var combination = 1; combination < 1 << payments.length; combination++) {
    final chosen = {
      for (var index = 0; index < payments.length; index++)
        if (combination & (1 << index) != 0) payments[index],
    };
    if (Money.sum(chosen.map((entry) => entry.amount)) == deducted) {
      return chosen;
    }
  }
  return const {};
}
