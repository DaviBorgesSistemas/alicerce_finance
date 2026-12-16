import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final portfolioQueryProvider =
    NotifierProvider<PortfolioQueryController, PortfolioQuery>(
      PortfolioQueryController.new,
    );

/// Busca, filtros e ordem da tabela da carteira (INV-11). Continuam iguais ao
/// sair e voltar para a tela; não gravam nada.
class PortfolioQueryController extends Notifier<PortfolioQuery> {
  @override
  PortfolioQuery build() => const PortfolioQuery();

  void search(String text) => state = state.copyWith(searchText: text);

  void filterByAssetClass(AssetClass? assetClass) => state = assetClass == null
      ? state.copyWith(clearAssetClass: true)
      : state.copyWith(assetClass: assetClass);

  void filterByGoal(InvestmentGoal? goal) => state = goal == null
      ? state.copyWith(clearGoal: true)
      : state.copyWith(goal: goal);

  void sortBy(PortfolioSortColumn column) => state = state.sortedBy(column);

  /// Tira busca e filtros; a ordem escolhida fica.
  void clearFilters() => state = state.copyWith(
    searchText: '',
    clearAssetClass: true,
    clearGoal: true,
  );
}

final selectedInvestmentIdsProvider =
    NotifierProvider<SelectedInvestmentIds, Set<String>>(
      SelectedInvestmentIds.new,
    );

/// Os ativos marcados nas caixas de seleção da tabela.
class SelectedInvestmentIds extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void selectAll(Iterable<String> ids) => state = {...state, ...ids};

  void clear() => state = const {};
}
