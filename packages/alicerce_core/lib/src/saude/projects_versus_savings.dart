import '../futuro/project.dart';
import '../shared/money.dart';

/// Quanto a família vai poupar nos próximos 6 anos, pelo plano de hoje,
/// contra o que os projetos desse prazo ainda precisam (SAU-10).
///
/// A poupança é a sobra mensal do plano (renda − gastos, pelas médias)
/// vezes 72 meses; sobra negativa conta como zero. Os projetos são os que
/// contam hoje (ativos e com a data por vir) e vencem em até 6 anos; de cada
/// um entra só o que falta guardar (valor necessário − já alocado), porque
/// o já alocado não sai da poupança futura.
///
/// ```dart
/// final check = ProjectsVersusSavings.of(
///   projects: projects,
///   today: DateTime(2026, 12, 16),
///   monthlySavings: plan.balance,
/// );
/// check.isCovered; // a poupança cobre o que os projetos ainda precisam?
/// ```
final class ProjectsVersusSavings {
  const ProjectsVersusSavings({
    required this.projectCount,
    required this.neededByProjects,
    required this.projectedSavings,
  });

  factory ProjectsVersusSavings.of({
    required Iterable<Project> projects,
    required DateTime today,
    required Money monthlySavings,
  }) {
    final inWindow = [
      for (final project in projects)
        if (project.countsToward(today) &&
            project.monthsUntilTarget(today) <= windowMonths)
          project,
    ];
    return ProjectsVersusSavings(
      projectCount: inWindow.length,
      neededByProjects: Money.sum(inWindow.map((project) => project.remaining)),
      projectedSavings: monthlySavings.isPositive
          ? monthlySavings * windowMonths
          : Money.zero,
    );
  }

  /// O prazo da comparação, em anos (e em meses).
  static const windowYears = 6;
  static const windowMonths = windowYears * 12;

  final int projectCount;

  /// O que os projetos do prazo ainda precisam receber.
  final Money neededByProjects;

  /// Quanto o plano poupa no prazo, se mantiver a sobra de hoje.
  final Money projectedSavings;

  /// Há projeto no prazo e algo a guardar para ele; sem isso não há o que
  /// comparar.
  bool get hasSomethingToCompare =>
      projectCount > 0 && neededByProjects.isPositive;

  bool get isCovered => projectedSavings >= neededByProjects;
}
