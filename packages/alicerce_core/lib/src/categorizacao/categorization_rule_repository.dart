import 'similarity_key.dart';

/// Regras que lembram a categoria escolhida para lançamentos parecidos.
abstract interface class CategorizationRuleRepository {
  /// Guarda que lançamentos com a [key] vão para a categoria [categoryId].
  /// Se já existe uma regra para a mesma [key], ela passa para a nova
  /// categoria. Lança [StateError] se a categoria não existir.
  Future<void> remember(SimilarityKey key, String categoryId);
}
