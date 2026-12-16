import 'match_type.dart';

/// Por que uma mudança nas regras de categorização não pôde ser feita. A
/// [message] já está pronta para mostrar ao usuário.
sealed class CategorizationRuleFailure implements Exception {
  const CategorizationRuleFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Já existe uma regra com o mesmo tipo de comparação e o mesmo texto.
final class RuleAlreadyExists extends CategorizationRuleFailure {
  RuleAlreadyExists({required MatchType matchType, required String pattern})
    : super(
        'Já existe a regra "${_describe(matchType)} $pattern". Edite essa '
        'regra em vez de criar outra.',
      );

  static String _describe(MatchType matchType) => switch (matchType) {
    MatchType.exact => 'é igual a',
    MatchType.startsWith => 'começa com',
    MatchType.contains => 'contém',
  };
}
