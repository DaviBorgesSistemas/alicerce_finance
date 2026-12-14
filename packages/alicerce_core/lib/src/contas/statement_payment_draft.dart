import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/stored_date.dart';

/// Pagamento de uma fatura de cartão: sai da conta e abate a fatura.
///
/// Vira dois lançamentos ligados, ambos na categoria neutra "Pagamento
/// fatura de cartão" (saída na conta, crédito no cartão), então não conta
/// como gasto: a compra já foi contada quando entrou na fatura.
final class StatementPaymentDraft {
  StatementPaymentDraft({
    required this.cardId,
    required this.statementMonth,
    required this.accountId,
    required this.amount,
    required DateTime? date,
  }) : date = date == null ? null : dateOnly(date);

  final String cardId;
  final Month statementMonth;

  /// Conta de onde sai o dinheiro.
  final String? accountId;

  /// Valor pago, positivo. Pode ser parcial.
  final Money? amount;
  final DateTime? date;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<StatementPaymentField, String> problems() => {
    if (accountId == null)
      StatementPaymentField.account: 'Escolha a conta que paga a fatura.',
    if (amount == null || !amount!.isPositive)
      StatementPaymentField.amount: 'Informe um valor maior que zero.',
    if (date == null)
      StatementPaymentField.date: 'Informe a data no formato 13/12/2026.',
  };

  bool get isValid => problems().isEmpty;
}

enum StatementPaymentField { account, amount, date }
