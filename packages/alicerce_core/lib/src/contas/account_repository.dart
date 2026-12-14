import '../shared/money.dart';
import 'account.dart';
import 'account_draft.dart';

/// Contas da família. As gravações lançam [ArgumentError] se o rascunho
/// tiver problemas ([AccountDraft.problems]) e [StateError] se a conta não
/// existir.
abstract interface class AccountRepository {
  /// Contas não excluídas, na ordem do cadastro. Emite de novo a cada
  /// mudança.
  Stream<List<Account>> watchAll();

  /// Cadastra a conta e devolve o id. O saldo informado conta como
  /// atualizado agora.
  Future<String> create(AccountDraft draft);

  /// Grava as alterações. Se o saldo mudou, ele conta como atualizado agora.
  Future<void> update(String id, AccountDraft draft);

  /// "Atualizar saldo": grava o saldo conferido no banco.
  Future<void> updateBalance(String id, Money balance);

  /// Exclusão lógica: os lançamentos da conta continuam no histórico.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
