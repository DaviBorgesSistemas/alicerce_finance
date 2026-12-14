import '../shared/money.dart';
import '../shared/stored_date.dart';

/// Transferência entre duas contas da família: vira dois lançamentos
/// ligados (saída na origem, entrada no destino), na categoria neutra
/// "Transferência entre contas", então não conta como gasto nem renda.
final class TransferDraft {
  TransferDraft({
    required this.fromAccountId,
    required this.toAccountId,
    required this.amount,
    required DateTime? date,
    String description = '',
  }) : date = date == null ? null : dateOnly(date),
       description = description.trim().isEmpty
           ? defaultDescription
           : description.trim();

  static const defaultDescription = 'Transferência';

  final String? fromAccountId;
  final String? toAccountId;

  /// Valor transferido, positivo.
  final Money? amount;
  final DateTime? date;
  final String description;

  /// A mesma transferência em outra data (ex.: ao duplicar).
  TransferDraft withDate(DateTime date) => TransferDraft(
    fromAccountId: fromAccountId,
    toAccountId: toAccountId,
    amount: amount,
    date: date,
    description: description,
  );

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<TransferField, String> problems() => {
    if (fromAccountId == null)
      TransferField.from: 'Escolha a conta de onde sai o dinheiro.',
    if (toAccountId == null)
      TransferField.to: 'Escolha a conta para onde vai o dinheiro.'
    else if (toAccountId == fromAccountId)
      TransferField.to: 'Escolha uma conta diferente da de origem.',
    if (amount == null || !amount!.isPositive)
      TransferField.amount: 'Informe um valor maior que zero.',
    if (date == null)
      TransferField.date: 'Informe a data no formato 13/12/2026.',
  };

  bool get isValid => problems().isEmpty;
}

enum TransferField { from, to, amount, date }
