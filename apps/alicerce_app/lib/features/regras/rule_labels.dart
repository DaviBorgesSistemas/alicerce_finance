import 'package:alicerce_core/alicerce_core.dart';

/// O tipo de comparação como aparece nas listas e nos botões: continua a
/// frase "Se o lançamento …".
String matchTypeLabel(MatchType matchType) => switch (matchType) {
  MatchType.contains => 'contém',
  MatchType.startsWith => 'começa com',
  MatchType.exact => 'é igual a',
};

/// Explica o tipo escolhido, com um exemplo.
String matchTypeHelp(MatchType matchType) => switch (matchType) {
  MatchType.contains =>
    'Acha o texto em qualquer parte. Ex.: "uber" acha "Pgto Uber *trip".',
  MatchType.startsWith =>
    'Acha o texto no começo. Ex.: "uber" acha "Uber *trip", não "Pgto Uber".',
  MatchType.exact =>
    'Só acha o texto inteiro. Ex.: "uber" acha "Uber", não "Uber *trip".',
};

/// O que mostrar quando uma mudança nas regras falha: a regra já traz a
/// mensagem pronta; qualquer outro erro vira um aviso genérico.
String ruleFailureMessage(Object error, {required String fallback}) =>
    error is CategorizationRuleFailure ? error.message : fallback;
