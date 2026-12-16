import '../shared/search_text.dart';
import 'categorization_rule.dart';

/// O conjunto de regras da família, pronto para categorizar lançamentos.
///
/// Quando mais de uma regra combina, vale a mais específica: texto igual,
/// depois "começa com", depois "contém"; no empate, o texto maior; e, se
/// ainda empatar, a ordem em que as regras foram dadas.
final class CategorizationRuleSet {
  CategorizationRuleSet(Iterable<CategorizationRule> rules)
    : _byPrecedence = _sortedByPrecedence(rules);

  final List<CategorizationRule> _byPrecedence;

  /// A categoria da primeira regra que combina com o [merchant] ou com a
  /// [description], ou `null` se nenhuma combina. No extrato só há um texto,
  /// por isso uma regra vale para os dois campos.
  String? categoryIdFor({String? merchant, required String description}) {
    final texts = [
      if (merchant != null) normalizeForSearch(merchant),
      normalizeForSearch(description),
    ].where((text) => text.isNotEmpty).toList();
    for (final rule in _byPrecedence) {
      if (texts.any(rule.matchesNormalized)) return rule.categoryId;
    }
    return null;
  }

  static List<CategorizationRule> _sortedByPrecedence(
    Iterable<CategorizationRule> rules,
  ) {
    final sorted = rules.toList();
    // `List.sort` não é estável: o índice mantém a ordem dada nos empates.
    final originalIndex = {
      for (final (index, rule) in sorted.indexed) rule: index,
    };
    sorted.sort((a, b) {
      final byType = a.matchType.index.compareTo(b.matchType.index);
      if (byType != 0) return byType;
      final byLength = b.pattern.length.compareTo(a.pattern.length);
      if (byLength != 0) return byLength;
      return originalIndex[a]!.compareTo(originalIndex[b]!);
    });
    return sorted;
  }
}
