import '../categorias/category.dart';
import '../shared/search_text.dart';
import 'transaction.dart';

/// Coluna pela qual a tabela de lançamentos está ordenada.
enum TransactionSortKey { date, category, merchant, amount }

/// Ordem da tabela de lançamentos. Clicar na mesma coluna inverte a ordem;
/// clicar em outra ordena por ela, do menor para o maior.
final class TransactionSort {
  const TransactionSort({
    this.key = TransactionSortKey.date,
    this.isAscending = true,
  });

  final TransactionSortKey key;
  final bool isAscending;

  /// A ordem depois de clicar na coluna [clicked].
  TransactionSort toggledBy(TransactionSortKey clicked) => clicked == key
      ? TransactionSort(key: key, isAscending: !isAscending)
      : TransactionSort(key: clicked);

  /// Cópia ordenada. Empates seguem a ordem do cadastro (o id), para a
  /// tabela não trocar linhas de lugar a cada atualização. Lançamentos sem
  /// categoria ficam depois dos categorizados (em ordem crescente).
  List<Transaction> apply(
    Iterable<Transaction> transactions,
    Map<String, Category> categoriesById,
  ) {
    int compareByKey(Transaction a, Transaction b) => switch (key) {
      TransactionSortKey.date => a.date.compareTo(b.date),
      TransactionSortKey.amount => a.amount.compareTo(b.amount),
      TransactionSortKey.merchant => normalizeForSearch(
        a.title,
      ).compareTo(normalizeForSearch(b.title)),
      TransactionSortKey.category => _compareCategories(
        categoriesById[a.categoryId],
        categoriesById[b.categoryId],
      ),
    };

    final direction = isAscending ? 1 : -1;
    return [...transactions]..sort((a, b) {
      final byKey = compareByKey(a, b) * direction;
      return byKey != 0 ? byKey : a.id.compareTo(b.id);
    });
  }

  static int _compareCategories(Category? a, Category? b) {
    if (a == null || b == null) {
      return (a == null ? 1 : 0) - (b == null ? 1 : 0);
    }
    return normalizeForSearch(a.name).compareTo(normalizeForSearch(b.name));
  }
}
