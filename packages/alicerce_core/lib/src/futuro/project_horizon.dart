/// Prazo de um projeto contado a partir de hoje (FUT-12, INV-05).
///
/// Os mesmos três prazos dos objetivos da carteira de investimentos.
enum ProjectHorizon {
  shortTerm('Curto prazo', 'até 2 anos', maxMonths: 24),
  mediumTerm('Médio prazo', '3 a 4 anos', maxMonths: 48),
  longTerm('Longo prazo', '5 anos ou mais');

  const ProjectHorizon(this.label, this.description, {this.maxMonths});

  final String label;

  /// Faixa em anos, para o subtítulo.
  final String description;

  /// Até quantos meses (inclusive) o projeto cabe neste prazo; `null` = sem
  /// limite.
  final int? maxMonths;

  /// O prazo de um projeto que vence daqui a [monthsUntilTarget] meses.
  /// Quem já passou da data não tem prazo: o chamador decide antes.
  static ProjectHorizon ofMonths(int monthsUntilTarget) => values.firstWhere(
    (horizon) =>
        horizon.maxMonths == null || monthsUntilTarget <= horizon.maxMonths!,
  );
}
