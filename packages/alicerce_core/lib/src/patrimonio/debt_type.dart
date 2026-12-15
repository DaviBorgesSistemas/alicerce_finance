/// Tipo de dívida (PAT-03). O [code] é o texto gravado em `debts.type`.
enum DebtType {
  financing('financiamento', 'Financiamento'),
  loan('emprestimo', 'Empréstimo / dívida');

  const DebtType(this.code, this.label);

  final String code;
  final String label;

  /// O tipo do texto gravado; texto desconhecido vale [loan].
  static DebtType fromCode(String code) =>
      values.firstWhere((type) => type.code == code, orElse: () => loan);
}
