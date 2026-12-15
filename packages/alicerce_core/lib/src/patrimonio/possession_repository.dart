import 'possession.dart';
import 'possession_draft.dart';

/// Bens da família. As gravações lançam [ArgumentError] se o rascunho tiver
/// problemas e [StateError] se o bem (ou o titular) não existir.
abstract interface class PossessionRepository {
  /// Bens não excluídos, do cadastro mais antigo ao mais novo. Emite de novo
  /// a cada mudança.
  Stream<List<Possession>> watchAll();

  /// Cadastra o bem e devolve o id.
  Future<String> create(PossessionDraft draft);

  Future<void> update(String id, PossessionDraft draft);

  /// Exclusão lógica.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
