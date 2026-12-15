/// Tipo de apólice (PRO-05). O [code] é o texto gravado em
/// `insurance_policies.type`.
enum InsuranceType {
  life('vida', 'Vida'),
  health('saude', 'Saúde'),
  auto('auto', 'Auto'),
  home('residencial', 'Residencial'),
  travel('viagem', 'Viagem'),
  other('outro', 'Outro');

  const InsuranceType(this.code, this.label);

  final String code;
  final String label;

  /// O tipo do texto gravado; texto desconhecido vale [other].
  static InsuranceType fromCode(String code) =>
      values.firstWhere((type) => type.code == code, orElse: () => other);
}
