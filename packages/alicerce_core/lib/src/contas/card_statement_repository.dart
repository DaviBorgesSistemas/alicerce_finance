import '../lancamentos/transaction.dart';
import '../shared/month.dart';
import 'card_statement.dart';
import 'statement_payment_draft.dart';

/// Faturas dos cartões da família. As gravações lançam [ArgumentError] se o
/// rascunho tiver problemas e [StateError] se a conta ou o cartão não
/// existirem.
abstract interface class CardStatementRepository {
  /// Totais de todas as faturas com lançamentos, de todos os cartões. Emite
  /// de novo a cada mudança. A soma é feita no banco.
  Stream<List<StatementTotals>> watchTotals();

  /// Lançamentos da fatura [month] do cartão [cardId], por data: as compras
  /// e os pagamentos.
  Stream<List<Transaction>> watchStatement(String cardId, Month month);

  /// Paga a fatura (ou parte dela) e devolve o id que liga os dois
  /// lançamentos criados.
  Future<String> pay(StatementPaymentDraft draft);
}
