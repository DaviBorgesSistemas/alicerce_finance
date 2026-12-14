import 'credit_card.dart';
import 'credit_card_draft.dart';

/// Cartões da família. As gravações lançam [ArgumentError] se o rascunho
/// tiver problemas ([CreditCardDraft.problems]) e [StateError] se o cartão
/// não existir.
abstract interface class CreditCardRepository {
  /// Cartões não excluídos, na ordem do cadastro. Emite de novo a cada
  /// mudança.
  Stream<List<CreditCard>> watchAll();

  /// Cadastra o cartão e devolve o id.
  Future<String> create(CreditCardDraft draft);

  Future<void> update(String id, CreditCardDraft draft);

  /// Exclusão lógica: os lançamentos do cartão continuam no histórico.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
