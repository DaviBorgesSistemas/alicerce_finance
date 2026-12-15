import '../shared/money.dart';
import 'project.dart';
import 'project_horizon.dart';
import 'project_priority.dart';

/// Totais dos projetos que contam de um mesmo prazo (FUT-12).
final class ProjectHorizonSummary {
  const ProjectHorizonSummary({
    required this.horizon,
    required this.projectCount,
    required this.target,
    required this.allocated,
    required this.monthlySaving,
  });

  final ProjectHorizon horizon;
  final int projectCount;

  /// Soma do valor necessário.
  final Money target;

  /// Soma do que já está guardado.
  final Money allocated;

  /// Quanto guardar por mês para chegar em todos, cada um até a sua data.
  final Money monthlySaving;

  /// Parte da meta já guardada (0 a 1; passa de 1 se sobrou).
  double get allocatedRatio =>
      target.isPositive ? allocated.cents / target.cents : 0;
}

/// Os três prazos, sempre na ordem curto, médio e longo, mesmo sem projetos.
/// Só entram projetos ativos com a data ainda por vir.
List<ProjectHorizonSummary> summarizeProjectsByHorizon(
  Iterable<Project> projects,
  DateTime today,
) {
  final counting = projects.where((project) => project.countsToward(today));
  return [
    for (final horizon in ProjectHorizon.values)
      _summarize(
        horizon,
        counting.where((project) => project.horizonAt(today) == horizon),
        today,
      ),
  ];
}

ProjectHorizonSummary _summarize(
  ProjectHorizon horizon,
  Iterable<Project> projects,
  DateTime today,
) => ProjectHorizonSummary(
  horizon: horizon,
  projectCount: projects.length,
  target: _sum(projects.map((project) => project.target)),
  allocated: _sum(projects.map((project) => project.allocated)),
  monthlySaving: _sum(
    projects.map((project) => project.monthlySavingNeeded(today)),
  ),
);

/// Um quadro da visão Prioridade: os projetos da prioridade, pela data, e o
/// total dos ativos (FUT-10).
final class ProjectPriorityColumn {
  const ProjectPriorityColumn({
    required this.priority,
    required this.projects,
    required this.activeCount,
    required this.activeTarget,
  });

  final ProjectPriority priority;

  /// Ativos e inativos, da data mais próxima para a mais distante.
  final List<Project> projects;
  final int activeCount;

  /// Soma do valor necessário só dos ativos.
  final Money activeTarget;
}

/// As três colunas, sempre na ordem essencial, desejo e sonho.
List<ProjectPriorityColumn> groupProjectsByPriority(
  Iterable<Project> projects,
) => [
  for (final priority in ProjectPriority.values)
    _columnOf(
      priority,
      projects.where((project) => project.priority == priority).toList()
        ..sort((a, b) => a.targetDate.compareTo(b.targetDate)),
    ),
];

ProjectPriorityColumn _columnOf(
  ProjectPriority priority,
  List<Project> projects,
) {
  final active = projects.where((project) => project.isActive);
  return ProjectPriorityColumn(
    priority: priority,
    projects: projects,
    activeCount: active.length,
    activeTarget: _sum(active.map((project) => project.target)),
  );
}

Money _sum(Iterable<Money> amounts) =>
    amounts.fold(Money.zero, (total, amount) => total + amount);
