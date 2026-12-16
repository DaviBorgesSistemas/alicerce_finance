import '../shared/search_text.dart';
import 'match_type.dart';

/// O que a família preenche ao criar ou editar uma regra.
final class CategorizationRuleDraft {
  CategorizationRuleDraft({
    required String text,
    required this.matchType,
    required this.categoryId,
  }) : pattern = normalizeForSearch(text);

  /// Texto curto demais combinaria com quase tudo ("a" está em quase todo
  /// estabelecimento). Vale para "contém" e "começa com".
  static const minPartialPatternLength = 3;

  /// Maior tamanho aceito, para a regra caber na lista.
  static const maxPatternLength = 80;

  final MatchType matchType;

  /// O texto normalizado, como é comparado e gravado.
  final String pattern;

  /// `null` enquanto a família não escolheu.
  final String? categoryId;

  /// Problemas que impedem salvar, por campo, prontos para a tela. Vazio =
  /// pode salvar.
  Map<CategorizationRuleField, String> problems() => {
    ..._patternProblem(),
    if (categoryId == null)
      CategorizationRuleField.category: 'Escolha a categoria.',
  };

  bool get isValid => problems().isEmpty;

  Map<CategorizationRuleField, String> _patternProblem() {
    if (pattern.isEmpty) {
      return {CategorizationRuleField.text: 'Digite o texto da regra.'};
    }
    if (pattern.length > maxPatternLength) {
      return {
        CategorizationRuleField.text:
            'O texto pode ter até $maxPatternLength letras.',
      };
    }
    final isPartial = matchType != MatchType.exact;
    if (isPartial && pattern.length < minPartialPatternLength) {
      return {
        CategorizationRuleField.text:
            'Use pelo menos $minPartialPatternLength letras: um texto muito '
            'curto combinaria com lançamentos demais.',
      };
    }
    return const {};
  }
}

enum CategorizationRuleField { text, category }
