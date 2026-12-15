import 'debt.dart';
import 'debt_draft.dart';

/// Financiamentos e dívidas da família. As gravações lançam [ArgumentError]
/// se o rascunho tiver problemas e [StateError] se a dívida não existir.
abstract interface class DebtRepository {
  /// Dívidas não excluídas, do cadastro mais antigo ao mais novo. Emite de
  /// novo a cada mudança.
  Stream<List<Debt>> watchAll();

  /// Cadastra a dívida e devolve o id.
  Future<String> create(DebtDraft draft);

  Future<void> update(String id, DebtDraft draft);

  /// Exclusão lógica.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
