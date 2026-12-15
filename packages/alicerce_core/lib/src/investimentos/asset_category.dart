/// Grande grupo do investimento (renda fixa, renda variável...).
///
/// O [label] é o texto gravado em `investments.category`.
enum AssetCategory {
  fixedIncome('Renda fixa'),
  variableIncome('Renda variável'),
  multimarket('Multimercado'),
  international('Internacional'),
  pension('Previdência'),
  other('Outros');

  const AssetCategory(this.label);

  final String label;

  /// A categoria do texto gravado; texto desconhecido vale [other].
  static AssetCategory fromLabel(String label) => values.firstWhere(
    (category) => category.label == label,
    orElse: () => other,
  );
}
