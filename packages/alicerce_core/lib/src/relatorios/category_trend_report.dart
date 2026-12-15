import '../categorias/category.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'category_month_total.dart';

/// Que lado da tendência por categoria está sendo visto.
enum TrendSide {
  /// Categorias de gasto e de investimento: o que saiu, menos estornos.
  expenses,

  /// Categorias de renda: o que entrou, menos devoluções.
  income,
}

/// Ordem das linhas da tendência.
enum TrendSort {
  /// Maior total nos meses fechados.
  total,

  /// Maior alta no último mês fechado (as sem comparação vão para o fim).
  change,

  /// Nome, de A a Z, sem diferenciar acentos.
  name,
}

/// Tendência por categoria: quanto cada categoria movimentou mês a mês,
/// a média, a parte no total e a variação do último mês fechado (regras
/// do protótipo, `docs/prototipo/alicerce/js/pages/relatorios.js`).
///
/// - Lançamentos sem categoria e categorias neutras ficam de fora.
/// - Média, parte no total e variação usam só os meses fechados (o mês
///   atual ainda está em andamento); a coluna dele aparece mesmo assim.
/// - Só aparecem as categorias que movimentaram algo no período.
final class CategoryTrendReport {
  const CategoryTrendReport._({
    required this.side,
    required this.months,
    required this.rows,
    required this.monthTotals,
    required this.averageTotal,
  });

  /// [months] vem do fluxo de caixa ([CashFlowReport.months]), do mais
  /// antigo ao mês atual, que é o último.
  factory CategoryTrendReport.build({
    required TrendSide side,
    required List<Month> months,
    required Iterable<CategoryMonthTotal> totals,
    required Map<String, Category> categoriesById,
    TrendSort sort = TrendSort.total,
  }) {
    final columnOf = {
      for (final (index, month) in months.indexed) month: index,
    };
    final amountsByCategoryId = <String, List<Money>>{};
    for (final total in totals) {
      final column = columnOf[total.month];
      final category = categoriesById[total.categoryId];
      if (column == null || category == null) continue;
      if (!_belongsTo(side, category.group.kind)) continue;
      final amounts = amountsByCategoryId.putIfAbsent(
        category.id,
        () => List.filled(months.length, Money.zero),
      );
      amounts[column] += switch (side) {
        TrendSide.expenses => total.expense - total.income,
        TrendSide.income => total.income - total.expense,
      };
    }

    final closedCount = months.isEmpty ? 0 : months.length - 1;
    final candidates = [
      for (final MapEntry(key: categoryId, value: amounts)
          in amountsByCategoryId.entries)
        if (Money.sum(amounts).isPositive)
          (category: categoriesById[categoryId]!, amounts: amounts),
    ];
    final grandClosedTotal = Money.sum(
      candidates.map((row) => _closedTotal(row.amounts)),
    );
    final rows = [
      for (final candidate in candidates)
        CategoryTrend._of(
          category: candidate.category,
          amounts: candidate.amounts,
          closedCount: closedCount,
          grandClosedTotal: grandClosedTotal,
        ),
    ]..sort(_comparatorFor(sort));

    final monthTotals = [
      for (var column = 0; column < months.length; column++)
        Money.sum(rows.map((row) => row.amounts[column])),
    ];
    return CategoryTrendReport._(
      side: side,
      months: months,
      rows: rows,
      monthTotals: monthTotals,
      averageTotal: closedCount == 0
          ? null
          : grandClosedTotal.dividedBy(closedCount),
    );
  }

  final TrendSide side;

  /// Colunas da tabela, do mais antigo ao mês atual.
  final List<Month> months;

  final List<CategoryTrend> rows;

  /// Soma das linhas em cada mês (o rodapé da tabela).
  final List<Money> monthTotals;

  /// Soma das médias; `null` se ainda não há mês fechado.
  final Money? averageTotal;

  bool get isEmpty => rows.isEmpty;

  /// Os mesmos números em outra ordem.
  CategoryTrendReport sortedBy(TrendSort sort) => CategoryTrendReport._(
    side: side,
    months: months,
    rows: [...rows]..sort(_comparatorFor(sort)),
    monthTotals: monthTotals,
    averageTotal: averageTotal,
  );

  static bool _belongsTo(TrendSide side, CategoryGroupKind kind) =>
      switch (side) {
        TrendSide.expenses =>
          kind == CategoryGroupKind.expense ||
              kind == CategoryGroupKind.investment,
        TrendSide.income => kind == CategoryGroupKind.income,
      };

  static Money _closedTotal(List<Money> amounts) => amounts.isEmpty
      ? Money.zero
      : Money.sum(amounts.take(amounts.length - 1));

  static int Function(CategoryTrend, CategoryTrend) _comparatorFor(
    TrendSort sort,
  ) => (a, b) {
    final byValue = switch (sort) {
      TrendSort.total => _compareTotals(a, b),
      TrendSort.change => _compareChanges(a, b),
      TrendSort.name => 0,
    };
    if (byValue != 0) return byValue;
    return normalizeForSearch(
      a.category.name,
    ).compareTo(normalizeForSearch(b.category.name));
  };

  /// Maior total fechado primeiro; no empate (ex.: ainda sem mês fechado),
  /// o maior no período todo.
  static int _compareTotals(CategoryTrend a, CategoryTrend b) {
    final byClosed = b.closedTotal.compareTo(a.closedTotal);
    if (byClosed != 0) return byClosed;
    return Money.sum(b.amounts).compareTo(Money.sum(a.amounts));
  }

  static int _compareChanges(CategoryTrend a, CategoryTrend b) {
    final changeA = a.change;
    final changeB = b.change;
    if (changeA == null || changeB == null) {
      if (changeA == changeB) return 0;
      return changeA == null ? 1 : -1;
    }
    return changeB.compareTo(changeA);
  }
}

/// Uma linha da tendência: a categoria e o que ela movimentou em cada mês.
final class CategoryTrend {
  const CategoryTrend._({
    required this.category,
    required this.amounts,
    required this.closedTotal,
    required this.average,
    required this.share,
    required this.change,
  });

  factory CategoryTrend._of({
    required Category category,
    required List<Money> amounts,
    required int closedCount,
    required Money grandClosedTotal,
  }) {
    final closed = amounts.take(closedCount).toList();
    final closedTotal = Money.sum(closed);
    return CategoryTrend._(
      category: category,
      amounts: List.unmodifiable(amounts),
      closedTotal: closedTotal,
      average: closedCount == 0 ? null : closedTotal.dividedBy(closedCount),
      share: grandClosedTotal.isPositive
          ? closedTotal.cents / grandClosedTotal.cents
          : 0,
      change: _lastClosedChange(closed),
    );
  }

  final Category category;

  /// Um valor por mês do relatório, na ordem de [CategoryTrendReport.months].
  /// Negativo quando os estornos superam o gasto no mês.
  final List<Money> amounts;

  /// Soma dos meses fechados.
  final Money closedTotal;

  /// Média dos meses fechados; `null` se ainda não há mês fechado.
  final Money? average;

  /// Parte desta categoria no total dos meses fechados (0,12 = 12%).
  final double share;

  /// Variação do último mês fechado sobre a média dos fechados anteriores
  /// (0,15 = 15% a mais); `null` sem meses para comparar ou sem gasto
  /// antes.
  final double? change;

  /// Ex.: em dezembro, novembro comparado com a média de junho a outubro.
  static double? _lastClosedChange(List<Money> closed) {
    if (closed.length < 2) return null;
    final previous = closed.take(closed.length - 1);
    final previousAverageCents =
        Money.sum(previous).cents / (closed.length - 1);
    if (previousAverageCents <= 0) return null;
    return (closed.last.cents - previousAverageCents) / previousAverageCents;
  }
}
