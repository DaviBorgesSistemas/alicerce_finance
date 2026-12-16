import 'project.dart';
import 'project_draft.dart';
import 'project_priority.dart';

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

  /// Liga ou desliga todos os projetos de uma prioridade de uma vez (a chave
  /// do alto de cada coluna). Só grava os que mudam de estado.
  Future<void> setPriorityActive(
    ProjectPriority priority, {
    required bool isActive,
  });

  /// Exclusão lógica.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
