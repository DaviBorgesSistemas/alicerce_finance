import '../categorias/category.dart';
import '../shared/search_text.dart';
import 'transaction.dart';
import 'transaction_draft.dart';

/// Filtros da tela de lançamentos. Todos os preenchidos precisam valer ao
/// mesmo tempo.
final class TransactionFilter {
  const TransactionFilter({
    this.text = '',
    this.groupId,
    this.categoryId,
    this.meansId,
    this.direction,
    this.onlyUncategorized = false,
  });

  static const none = TransactionFilter();

  /// Busca no estabelecimento, na descrição, nas tags, nas observações e no
  /// nome da categoria, sem diferenciar maiúsculas nem acentos.
  final String text;

  /// Classificação.
  final String? groupId;
  final String? categoryId;

  /// Id da conta ou do cartão.
  final String? meansId;

  /// Só entradas ou só saídas; `null` = as duas.
  final TransactionDirection? direction;
  final bool onlyUncategorized;

  bool get isActive =>
      text.trim().isNotEmpty ||
      groupId != null ||
      categoryId != null ||
      meansId != null ||
      direction != null ||
      onlyUncategorized;

  /// Cópia com campos trocados. Para limpar um campo que aceita `null`,
  /// passe uma função que devolve `null`: `copyWith(groupId: () => null)`.
  TransactionFilter copyWith({
    String? text,
    String? Function()? groupId,
    String? Function()? categoryId,
    String? Function()? meansId,
    TransactionDirection? Function()? direction,
    bool? onlyUncategorized,
  }) => TransactionFilter(
    text: text ?? this.text,
    groupId: groupId == null ? this.groupId : groupId(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    meansId: meansId == null ? this.meansId : meansId(),
    direction: direction == null ? this.direction : direction(),
    onlyUncategorized: onlyUncategorized ?? this.onlyUncategorized,
  );

  /// Os lançamentos que passam pelo filtro, na mesma ordem.
  List<Transaction> apply(
    Iterable<Transaction> transactions,
    Map<String, Category> categoriesById,
  ) {
    final searchKey = normalizeForSearch(text);
    return [
      for (final transaction in transactions)
        if (_matches(
          transaction,
          categoriesById[transaction.categoryId],
          searchKey,
        ))
          transaction,
    ];
  }

  bool _matches(Transaction transaction, Category? category, String searchKey) {
    if (!_matchesText(transaction, category, searchKey)) return false;
    if (onlyUncategorized && !transaction.isUncategorized) return false;
    if (groupId != null && category?.group.id != groupId) return false;
    if (categoryId != null && transaction.categoryId != categoryId) {
      return false;
    }
    if (meansId != null && transaction.means.id != meansId) return false;
    return switch (direction) {
      null => true,
      TransactionDirection.income => transaction.isIncome,
      TransactionDirection.expense => !transaction.isIncome,
    };
  }

  static bool _matchesText(
    Transaction transaction,
    Category? category,
    String searchKey,
  ) {
    if (searchKey.isEmpty) return true;
    final searchable = [
      transaction.merchant,
      transaction.description,
      transaction.notes ?? '',
      ...transaction.tags,
      category?.name ?? '',
    ].join(' ');
    return normalizeForSearch(searchable).contains(searchKey);
  }
}
