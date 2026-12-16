/// Quantos lançamentos (não excluídos) usam cada categoria e subcategoria:
/// o número que a tela Categorias mostra ao lado de cada uma.
final class CategoryUsage {
  const CategoryUsage({
    this.transactionsByCategoryId = const {},
    this.transactionsBySubcategoryId = const {},
  });

  static const none = CategoryUsage();

  final Map<String, int> transactionsByCategoryId;
  final Map<String, int> transactionsBySubcategoryId;

  int transactionsOfCategory(String categoryId) =>
      transactionsByCategoryId[categoryId] ?? 0;

  int transactionsOfSubcategory(String subcategoryId) =>
      transactionsBySubcategoryId[subcategoryId] ?? 0;
}
