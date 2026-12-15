/// Tipo de bem (PAT-02). O [code] é o texto gravado em `assets.type`.
enum PossessionType {
  realEstate('imovel', 'Imóvel'),
  vehicle('veiculo', 'Veículo'),
  other('outro', 'Outro bem');

  const PossessionType(this.code, this.label);

  final String code;
  final String label;

  /// O tipo do texto gravado; texto desconhecido vale [other].
  static PossessionType fromCode(String code) =>
      values.firstWhere((type) => type.code == code, orElse: () => other);
}
