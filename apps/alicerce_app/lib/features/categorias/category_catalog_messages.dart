import 'package:alicerce_core/alicerce_core.dart';

/// O que mostrar quando uma mudança no cadastro falha: a regra do cadastro
/// já traz a mensagem pronta; qualquer outro erro vira um aviso genérico.
String catalogFailureMessage(Object error, {required String fallback}) =>
    error is CategoryCatalogFailure ? error.message : fallback;

/// O nome de cada tipo de classificação na tela.
String groupKindLabel(CategoryGroupKind kind) => switch (kind) {
  CategoryGroupKind.income => 'Entrada',
  CategoryGroupKind.expense => 'Saída',
  CategoryGroupKind.investment => 'Investimento',
  CategoryGroupKind.neutral => 'Neutra (não conta)',
};

/// Explica como os lançamentos da classificação contam nos totais.
String groupKindHelp(CategoryGroupKind kind) => switch (kind) {
  CategoryGroupKind.income => 'Entra nas receitas do mês.',
  CategoryGroupKind.expense => 'Conta como gasto do mês.',
  CategoryGroupKind.investment => 'Conta como gasto no plano e na carteira.',
  CategoryGroupKind.neutral =>
    'Não conta como entrada nem saída (faturas, transferências e resgates).',
};
