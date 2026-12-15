import 'insurance_policy.dart';
import 'insurance_policy_draft.dart';

/// Apólices da família. As gravações lançam [ArgumentError] se o rascunho
/// tiver problemas e [StateError] se a apólice ou a pessoa segurada não
/// existir.
abstract interface class InsurancePolicyRepository {
  /// Apólices não excluídas, da mais antiga à mais nova. Emite de novo a
  /// cada mudança.
  Stream<List<InsurancePolicy>> watchAll();

  /// Cadastra a apólice e devolve o id.
  Future<String> create(InsurancePolicyDraft draft);

  Future<void> update(String id, InsurancePolicyDraft draft);

  /// Exclusão lógica.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
