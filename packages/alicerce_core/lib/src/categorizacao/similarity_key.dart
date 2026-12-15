import '../lancamentos/transaction.dart';
import '../shared/search_text.dart';

/// Em qual campo do lançamento a [SimilarityKey] compara o texto.
/// Os nomes são os valores da coluna `categorization_rules.match_field`.
enum MatchField { merchant, description }

/// O que faz dois lançamentos serem "semelhantes": o mesmo estabelecimento
/// ou, quando não há estabelecimento, a mesma descrição.
///
/// É também o que uma regra de categorização guarda para reconhecer, depois,
/// lançamentos novos (importação).
final class SimilarityKey {
  const SimilarityKey({required this.field, required this.pattern});

  /// A chave de [transaction], ou `null` se ela não serve para comparar:
  /// transferência, lançamento sem texto, ou descrição genérica de PIX.
  static SimilarityKey? of(Transaction transaction) {
    if (transaction.isTransfer) return null;
    final merchant = normalizeForSearch(transaction.merchant);
    if (merchant.isNotEmpty) {
      return SimilarityKey(field: MatchField.merchant, pattern: merchant);
    }
    final description = normalizeForSearch(transaction.description);
    if (description.isEmpty || isGenericDescription(description)) return null;
    return SimilarityKey(field: MatchField.description, pattern: description);
  }

  final MatchField field;

  /// Texto normalizado (minúsculas, sem acentos nem espaços repetidos).
  final String pattern;

  /// Se [transaction] é semelhante à que originou a chave.
  bool matches(Transaction transaction) {
    if (transaction.isTransfer) return false;
    final merchant = normalizeForSearch(transaction.merchant);
    return switch (field) {
      MatchField.merchant => merchant == pattern,
      // Com estabelecimento, o lançamento é comparado por ele, não pela
      // descrição.
      MatchField.description =>
        merchant.isEmpty &&
            normalizeForSearch(transaction.description) == pattern,
    };
  }

  /// "PIX enviado", "Transferência": a mesma descrição não quer dizer o mesmo
  /// destino, então não vira critério de semelhança nem de recorrência.
  /// Recebe a descrição já normalizada (`normalizeForSearch`).
  static bool isGenericDescription(String normalizedDescription) =>
      normalizedDescription.startsWith('pix') ||
      normalizedDescription.startsWith('transfer');

  @override
  bool operator ==(Object other) =>
      other is SimilarityKey &&
      other.field == field &&
      other.pattern == pattern;

  @override
  int get hashCode => Object.hash(field, pattern);
}
