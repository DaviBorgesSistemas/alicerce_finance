import 'project.dart';
import 'project_draft.dart';

/// Projetos de vida da família. As gravações lançam [ArgumentError] se o
/// rascunho tiver problemas e [StateError] se o projeto não existir.
abstract interface class ProjectRepository {
  /// Projetos não excluídos, do cadastro mais antigo ao mais novo. Emite de
  /// novo a cada mudança.
  Stream<List<Project>> watchAll();

  /// Cadastra o projeto e devolve o id.
  Future<String> create(ProjectDraft draft);

  Future<void> update(String id, ProjectDraft draft);

  /// Liga ou desliga o projeto sem mexer no resto (a chave do cartão).
  Future<void> setActive(String id, {required bool isActive});

  /// Exclusão lógica.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
