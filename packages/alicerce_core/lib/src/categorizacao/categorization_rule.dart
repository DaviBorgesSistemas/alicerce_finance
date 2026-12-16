import 'match_type.dart';
import 'similarity_key.dart';

/// Uma regra de categorização: lançamentos cujo texto combina com o
/// [pattern] vão para a categoria [categoryId] ao serem importados.
final class CategorizationRule {
  const CategorizationRule({
    required this.id,
    required this.field,
    required this.matchType,
    required this.pattern,
    required this.categoryId,
  });

  final String id;

  /// Em que campo a regra nasceu. A importação compara o texto com o
  /// estabelecimento e com a descrição do extrato, qualquer que seja o campo.
  final MatchField field;
  final MatchType matchType;

  /// Texto normalizado (minúsculas, sem acentos nem espaços repetidos).
  final String pattern;
  final String categoryId;

  /// Se o [normalizedText] combina com a regra.
  bool matchesNormalized(String normalizedText) =>
      matchType.matches(normalizedText, pattern);
}
