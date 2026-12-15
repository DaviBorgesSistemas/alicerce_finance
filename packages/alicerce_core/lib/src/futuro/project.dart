import '../shared/money.dart';
import 'project_draft.dart';
import 'project_horizon.dart';
import 'project_priority.dart';

/// Um projeto de vida da família: o que querem conquistar, até quando e
/// quanto já guardaram para isso (FUT-09).
final class Project {
  const Project({
    required this.id,
    required this.name,
    required this.targetDate,
    required this.priority,
    required this.target,
    required this.allocated,
    required this.isActive,
    this.categoryId,
  });

  final String id;

  /// "Troca do carro", "Viagem".
  final String name;

  /// Categoria da classificação Projetos (o "tipo" na tela); `null` = sem tipo.
  final String? categoryId;

  /// Data prevista, só o dia.
  final DateTime targetDate;
  final ProjectPriority priority;

  /// Valor necessário.
  final Money target;

  /// Quanto já está guardado, informado pela família.
  final Money allocated;

  /// Projeto inativo não entra em totais, resumo, saúde financeira nem Agenda
  /// (FUT-13).
  final bool isActive;

  /// Quanto falta guardar; nunca negativo.
  Money get remaining => allocated >= target ? Money.zero : target - allocated;

  /// Quanto já está guardado da meta (0 a 1 ou mais); 0 se não há meta.
  double get allocatedRatio =>
      target.isPositive ? allocated.cents / target.cents : 0;

  /// Meses de calendário até a data, contando só ano e mês como o protótipo:
  /// 0 = este mês, negativo = já passou.
  int monthsUntilTarget(DateTime today) =>
      (targetDate.year - today.year) * 12 + (targetDate.month - today.month);

  /// A data já passou (o mês da data ficou para trás).
  bool isPast(DateTime today) => monthsUntilTarget(today) < 0;

  /// O projeto conta nos totais de hoje: ativo e com a data ainda por vir.
  bool countsToward(DateTime today) => isActive && !isPast(today);

  /// Prazo a partir de hoje; `null` se a data já passou.
  ProjectHorizon? horizonAt(DateTime today) {
    final months = monthsUntilTarget(today);
    return months < 0 ? null : ProjectHorizon.ofMonths(months);
  }

  /// Quanto guardar por mês até a data (no mínimo 1 mês). Zero se já está
  /// completo ou se a data passou.
  Money monthlySavingNeeded(DateTime today) {
    if (isPast(today) || remaining.isZero) return Money.zero;
    final months = monthsUntilTarget(today);
    return remaining.dividedBy(months < 1 ? 1 : months);
  }

  /// Os dados editáveis, para abrir o formulário de edição.
  ProjectDraft toDraft() => ProjectDraft(
    name: name,
    categoryId: categoryId,
    targetDate: targetDate,
    priority: priority,
    target: target,
    allocated: allocated,
    isActive: isActive,
  );
}
