import '../categorizacao/similarity_key.dart';
import '../shared/month.dart';
import 'transaction.dart';
import 'transaction_draft.dart';
import 'transfer_draft.dart';

/// Lançamentos da família. As gravações lançam [ArgumentError] se o
/// rascunho tiver problemas e [StateError] se o lançamento, a conta ou o
/// cartão não existirem.
abstract interface class TransactionRepository {
  /// Lançamentos não excluídos com data no [month], por data. Emite de novo
  /// a cada mudança.
  Stream<List<Transaction>> watchMonth(Month month);

  /// Os [limit] lançamentos não excluídos mais recentes, de qualquer mês,
  /// do mais novo para o mais antigo. Emite de novo a cada mudança.
  /// Usada pela tela Início ("Últimos lançamentos").
  Stream<List<Transaction>> watchRecent({int limit = 5});

  /// Os [limit] lançamentos mais recentes, de **qualquer mês**, que contêm o
  /// [text] no estabelecimento, na descrição, nas observações ou nas tags,
  /// sem diferenciar maiúsculas nem acentos. Texto vazio não acha nada.
  /// Usada pela busca global (Ctrl+K).
  Future<List<Transaction>> search(String text, {int limit = 8});

  /// Lança e devolve os ids criados: um, ou um por parcela numa compra
  /// parcelada. No cartão, o mês da fatura é calculado pela data.
  Future<List<String>> create(TransactionDraft draft);

  /// Lança vários de uma vez, numa transação só: se um rascunho tiver
  /// problema, nenhum é gravado. Devolve todos os ids criados, para o
  /// "Desfazer". Usada no "Lançar todos" dos previstos.
  Future<List<String>> createAll(List<TransactionDraft> drafts);

  /// Grava as alterações de um lançamento (uma parcela é alterada sozinha).
  /// No cartão, o mês da fatura é recalculado se a data ou o cartão
  /// mudarem. Transferências mudam por [updateTransfer].
  Future<void> update(String id, TransactionDraft draft);

  /// Cria os dois lados da transferência e devolve o id que os liga.
  Future<String> createTransfer(TransferDraft draft);

  /// Os dados da transferência [transferId], para o formulário de edição.
  Future<TransferDraft> findTransfer(String transferId);

  /// Grava as alterações nos dois lados da transferência.
  Future<void> updateTransfer(String transferId, TransferDraft draft);

  /// Exclusão lógica. Excluir um lado de uma transferência exclui também o
  /// outro. Devolve todos os ids excluídos, para o "Desfazer".
  Future<List<String>> delete(Iterable<String> ids);

  /// Desfaz a exclusão.
  Future<void> restore(Iterable<String> ids);

  /// Categoriza os lançamentos de uma vez (seleção em massa).
  Future<void> setCategory(Iterable<String> ids, String categoryId);

  /// Ids dos lançamentos sem categoria, de qualquer mês, semelhantes à [key].
  Future<List<String>> findUncategorizedMatching(SimilarityKey key);

  /// Acrescenta a [tag] aos lançamentos (os que já têm ficam como estão).
  Future<void> addTag(Iterable<String> ids, String tag);
}
