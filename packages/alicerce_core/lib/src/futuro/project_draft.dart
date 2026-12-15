import '../shared/money.dart';
import 'project_priority.dart';

/// O que a família preenche ao cadastrar ou editar um projeto, já limpo (sem
/// espaços sobrando).
final class ProjectDraft {
  ProjectDraft({
    required String name,
    required DateTime targetDate,
    this.categoryId,
    this.priority = ProjectPriority.essential,
    this.target = Money.zero,
    this.allocated = Money.zero,
    this.isActive = true,
  }) : name = name.trim(),
       targetDate = DateTime(targetDate.year, targetDate.month, targetDate.day);

  final String name;

  /// Categoria da classificação Projetos; `null` = sem tipo.
  final String? categoryId;

  /// Data prevista, só o dia.
  final DateTime targetDate;
  final ProjectPriority priority;

  /// Valor necessário.
  final Money target;

  /// Quanto já está guardado.
  final Money allocated;
  final bool isActive;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<ProjectField, String> problems() => {
    if (name.isEmpty) ProjectField.name: 'Dê um nome ao projeto.',
    if (target.isNegative)
      ProjectField.target: 'O valor necessário não pode ser negativo.',
    if (allocated.isNegative)
      ProjectField.allocated: 'O valor já alocado não pode ser negativo.',
  };

  bool get isValid => problems().isEmpty;
}

enum ProjectField { name, target, allocated }
