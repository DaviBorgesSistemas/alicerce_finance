/// Como o texto de uma regra é comparado com o do lançamento.
///
/// A ordem dos valores é a da precedência: quando mais de uma regra combina,
/// a de texto igual vale mais que a de "começa com", que vale mais que a de
/// "contém" (ver [CategorizationRuleSet]).
enum MatchType {
  /// O lançamento tem exatamente o texto da regra.
  exact('exact'),

  /// O lançamento começa com o texto da regra.
  startsWith('starts_with'),

  /// O lançamento tem o texto da regra em qualquer parte.
  contains('contains');

  const MatchType(this.storedValue);

  /// O valor da coluna `categorization_rules.match_type`.
  final String storedValue;

  /// Lança [ArgumentError] se [value] não for um valor gravado conhecido.
  static MatchType fromStoredValue(String value) => values.firstWhere(
    (type) => type.storedValue == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'tipo desconhecido'),
  );

  /// Se o [text] já normalizado combina com o [pattern] já normalizado.
  bool matches(String text, String pattern) => switch (this) {
    MatchType.exact => text == pattern,
    MatchType.startsWith => text.startsWith(pattern),
    MatchType.contains => text.contains(pattern),
  };
}
