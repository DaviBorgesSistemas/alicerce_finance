import '../shared/search_text.dart';
import 'asset_class.dart';
import 'investment.dart';
import 'investment_goal.dart';

/// Colunas pelas quais a tabela da carteira se ordena (INV-11).
enum PortfolioSortColumn {
  product,
  assetClass,
  category,
  liquidity,
  institution,
  balance,
}

/// O que a família pediu para ver na carteira: texto, filtros e ordem
/// (INV-11). Não grava nada; só decide quais ativos aparecem e em que ordem.
///
/// ```dart
/// const query = PortfolioQuery(searchText: 'tesouro');
/// final visible = query.apply(investments, institutionNameOf: nameOf);
/// ```
final class PortfolioQuery {
  const PortfolioQuery({
    this.searchText = '',
    this.assetClass,
    this.goal,
    this.sortColumn = PortfolioSortColumn.balance,
    this.isAscending = false,
  });

  /// Procura no produto e no nome da instituição, sem diferenciar acento nem
  /// maiúsculas.
  final String searchText;
  final AssetClass? assetClass;
  final InvestmentGoal? goal;
  final PortfolioSortColumn sortColumn;
  final bool isAscending;

  /// Algum filtro está ligado (a ordem não conta como filtro).
  bool get hasFilter =>
      normalizeForSearch(searchText).isNotEmpty ||
      assetClass != null ||
      goal != null;

  PortfolioQuery copyWith({
    String? searchText,
    AssetClass? assetClass,
    bool clearAssetClass = false,
    InvestmentGoal? goal,
    bool clearGoal = false,
    PortfolioSortColumn? sortColumn,
    bool? isAscending,
  }) => PortfolioQuery(
    searchText: searchText ?? this.searchText,
    assetClass: clearAssetClass ? null : assetClass ?? this.assetClass,
    goal: clearGoal ? null : goal ?? this.goal,
    sortColumn: sortColumn ?? this.sortColumn,
    isAscending: isAscending ?? this.isAscending,
  );

  /// Clicar de novo na coluna que já ordena inverte o sentido; numa coluna
  /// nova, texto começa de A a Z e saldo do maior para o menor.
  PortfolioQuery sortedBy(PortfolioSortColumn column) {
    if (column == sortColumn) return copyWith(isAscending: !isAscending);
    return copyWith(
      sortColumn: column,
      isAscending: column != PortfolioSortColumn.balance,
    );
  }

  /// Os ativos que passam nos filtros, na ordem pedida. Empate no critério
  /// desempata pelo nome do produto, para a ordem não pular entre redesenhos.
  List<Investment> apply(
    Iterable<Investment> investments, {
    required String Function(String accountId) institutionNameOf,
  }) {
    final wantedText = normalizeForSearch(searchText);
    bool matches(Investment investment) {
      if (assetClass != null && investment.assetClass != assetClass) {
        return false;
      }
      if (goal != null && investment.goal != goal) return false;
      if (wantedText.isEmpty) return true;
      final haystack = normalizeForSearch(
        '${investment.product} ${institutionNameOf(investment.accountId)}',
      );
      return haystack.contains(wantedText);
    }

    int compare(Investment a, Investment b) {
      final byColumn = switch (sortColumn) {
        PortfolioSortColumn.product => _text(a.product, b.product),
        PortfolioSortColumn.assetClass => _text(
          a.assetClass.label,
          b.assetClass.label,
        ),
        PortfolioSortColumn.category => _text(
          a.category.label,
          b.category.label,
        ),
        PortfolioSortColumn.liquidity => a.liquidity.index.compareTo(
          b.liquidity.index,
        ),
        PortfolioSortColumn.institution => _text(
          institutionNameOf(a.accountId),
          institutionNameOf(b.accountId),
        ),
        PortfolioSortColumn.balance => a.balance.compareTo(b.balance),
      };
      final directed = isAscending ? byColumn : -byColumn;
      return directed != 0 ? directed : _text(a.product, b.product);
    }

    return investments.where(matches).toList()..sort(compare);
  }

  static int _text(String a, String b) =>
      normalizeForSearch(a).compareTo(normalizeForSearch(b));
}
