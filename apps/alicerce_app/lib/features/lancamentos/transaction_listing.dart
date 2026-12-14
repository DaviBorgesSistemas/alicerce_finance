import 'package:alicerce_core/alicerce_core.dart';

/// Tudo o que a tela de lançamentos mostra de um mês, já calculado pelas
/// regras do core: os widgets só desenham.
final class TransactionListing {
  const TransactionListing._({
    required this.monthTransactions,
    required this.categoriesById,
    required this.visible,
    required this.summary,
    required this.previousSummary,
    required this.uncategorizedCount,
    required this.visibleTotal,
    required this.selected,
  });

  factory TransactionListing.build({
    required List<Transaction> monthTransactions,
    required List<Transaction> previousMonthTransactions,
    required List<Category> categories,
    required TransactionFilter filter,
    required TransactionSort sort,
    required Set<String> selectedIds,
  }) {
    final categoriesById = {
      for (final category in categories) category.id: category,
    };
    final visible = sort.apply(
      filter.apply(monthTransactions, categoriesById),
      categoriesById,
    );
    return TransactionListing._(
      monthTransactions: monthTransactions,
      categoriesById: categoriesById,
      visible: visible,
      summary: MonthSummary.of(monthTransactions, categoriesById),
      previousSummary: MonthSummary.of(
        previousMonthTransactions,
        categoriesById,
      ),
      uncategorizedCount: monthTransactions
          .where((transaction) => transaction.isUncategorized)
          .length,
      visibleTotal: Money.sum(visible.map((transaction) => transaction.amount)),
      selected: [
        for (final transaction in monthTransactions)
          if (selectedIds.contains(transaction.id)) transaction,
      ],
    );
  }

  /// Todos os lançamentos do mês, sem filtro.
  final List<Transaction> monthTransactions;
  final Map<String, Category> categoriesById;

  /// Os que passam pelo filtro, na ordem escolhida.
  final List<Transaction> visible;
  final MonthSummary summary;
  final MonthSummary previousSummary;
  final int uncategorizedCount;

  /// Soma dos lançamentos exibidos (rodapé da tabela).
  final Money visibleTotal;

  /// Selecionados que estão neste mês.
  final List<Transaction> selected;

  bool get isMonthEmpty => monthTransactions.isEmpty;

  bool get areAllVisibleSelected {
    final selectedIds = {for (final transaction in selected) transaction.id};
    return visible.isNotEmpty &&
        visible.every((transaction) => selectedIds.contains(transaction.id));
  }
}
