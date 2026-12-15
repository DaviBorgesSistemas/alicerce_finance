/// Para que serve o dinheiro de um investimento (INV-04 a INV-06).
///
/// O [code] é o gravado em `investments.goal` (`docs/banco/schema.sql`).
enum InvestmentGoal {
  unallocated('livre', 'Não alocado'),
  emergencyReserve('reserva', 'Reserva de emergência'),
  shortTermProjects('curto', 'Projetos · curto prazo'),
  mediumTermProjects('medio', 'Projetos · médio prazo'),
  longTermProjects('longo', 'Projetos · longo prazo'),
  financialIndependence('independencia', 'Independência financeira');

  const InvestmentGoal(this.code, this.label);

  final String code;
  final String label;

  /// O objetivo do [code] gravado; código desconhecido vale "não alocado".
  static InvestmentGoal fromCode(String code) =>
      values.firstWhere((goal) => goal.code == code, orElse: () => unallocated);
}
