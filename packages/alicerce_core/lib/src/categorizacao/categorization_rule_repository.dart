import 'categorization_rule.dart';
import 'categorization_rule_draft.dart';
import 'categorization_rule_failure.dart';
import 'similarity_key.dart';

/// Regras que dão categoria a lançamentos parecidos: as que a família
/// escreve na tela de regras e as que "Aplicar aos semelhantes" guarda.
abstract interface class CategorizationRuleRepository {
  /// As regras da família, sem as excluídas, atualizadas a cada mudança.
  Stream<List<CategorizationRule>> watchAll();

  /// Guarda que lançamentos com a [key] vão para a categoria [categoryId].
  /// Se já existe uma regra para a mesma [key], ela passa para a nova
  /// categoria. Lança [StateError] se a categoria não existir.
  Future<void> remember(SimilarityKey key, String categoryId);

  /// Cria uma regra. Lança [RuleAlreadyExists] se já há uma igual e
  /// [StateError] se a categoria não existir.
  Future<void> create(CategorizationRuleDraft draft);

  /// Troca o texto, o tipo de comparação e a categoria da regra [id].
  /// Lança [RuleAlreadyExists] se outra regra já é igual e [StateError] se a
  /// regra ou a categoria não existirem.
  Future<void> update(String id, CategorizationRuleDraft draft);

  /// Exclui a regra [id]; os lançamentos já categorizados não mudam.
  Future<void> delete(String id);

  /// Desfaz [delete]. Lança [RuleAlreadyExists] se, nesse meio-tempo, outra
  /// regra igual foi criada.
  Future<void> restore(String id);
}
