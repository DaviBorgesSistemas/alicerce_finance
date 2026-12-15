import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// O que a tela de lançamentos está mostrando: mês, filtros, ordem e
/// seleção. Continua igual ao sair e voltar para a tela.
@immutable
final class LancamentosView {
  const LancamentosView({
    required this.month,
    this.filter = TransactionFilter.none,
    this.sort = const TransactionSort(),
    this.selectedIds = const {},
    this.isFilterBarOpen = false,
    this.isShowingExpected = false,
  });

  final Month month;
  final TransactionFilter filter;
  final TransactionSort sort;
  final Set<String> selectedIds;
  final bool isFilterBarOpen;

  /// A lista dos previstos do mês aberta (senão, só o resumo).
  final bool isShowingExpected;

  LancamentosView copyWith({
    Month? month,
    TransactionFilter? filter,
    TransactionSort? sort,
    Set<String>? selectedIds,
    bool? isFilterBarOpen,
    bool? isShowingExpected,
  }) => LancamentosView(
    month: month ?? this.month,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    selectedIds: selectedIds ?? this.selectedIds,
    isFilterBarOpen: isFilterBarOpen ?? this.isFilterBarOpen,
    isShowingExpected: isShowingExpected ?? this.isShowingExpected,
  );
}

final lancamentosControllerProvider =
    NotifierProvider<LancamentosController, LancamentosView>(
      LancamentosController.new,
    );

/// Muda o que a tela de lançamentos mostra. Não grava nada.
class LancamentosController extends Notifier<LancamentosView> {
  @override
  LancamentosView build() =>
      LancamentosView(month: Month.of(ref.read(clockProvider)()));

  /// Trocar de mês limpa a seleção: os selecionados não estariam visíveis.
  void showMonth(Month month) {
    if (month == state.month) return;
    state = state.copyWith(month: month, selectedIds: const {});
  }

  void showPreviousMonth() => showMonth(state.month.previous);

  void showNextMonth() => showMonth(state.month.next);

  void toggleFilterBar() =>
      state = state.copyWith(isFilterBarOpen: !state.isFilterBarOpen);

  void toggleExpected() =>
      state = state.copyWith(isShowingExpected: !state.isShowingExpected);

  void updateFilter(TransactionFilter filter) =>
      state = state.copyWith(filter: filter);

  void clearFilters() => state = state.copyWith(filter: TransactionFilter.none);

  /// Atalho do aviso "N lançamentos sem categoria": liga ou desliga o
  /// filtro e abre a barra de filtros para ele ficar visível.
  void toggleOnlyUncategorized() {
    final isOn = !state.filter.onlyUncategorized;
    state = state.copyWith(
      filter: state.filter.copyWith(onlyUncategorized: isOn),
      isFilterBarOpen: isOn || state.isFilterBarOpen,
    );
  }

  /// Mostra só os sem categoria, com a barra de filtros aberta (atalho depois
  /// de importar um extrato).
  void showOnlyUncategorized() => state = state.copyWith(
    filter: state.filter.copyWith(onlyUncategorized: true),
    isFilterBarOpen: true,
  );

  /// Mostra só o que passa por [filter], com a barra de filtros aberta para
  /// o usuário ver o que está filtrando (atalho da busca global).
  void showFiltered(TransactionFilter filter) => state = state.copyWith(
    filter: filter,
    isFilterBarOpen: true,
    selectedIds: const {},
  );

  /// Vai para [month] sem filtros, para o lançamento procurado aparecer.
  void showMonthWithoutFilters(Month month) => state = state.copyWith(
    month: month,
    filter: TransactionFilter.none,
    selectedIds: const {},
  );

  void sortBy(TransactionSortKey key) =>
      state = state.copyWith(sort: state.sort.toggledBy(key));

  void setSelected(String id, {required bool isSelected}) {
    final selected = {...state.selectedIds};
    isSelected ? selected.add(id) : selected.remove(id);
    state = state.copyWith(selectedIds: selected);
  }

  void selectAll(Iterable<String> ids) =>
      state = state.copyWith(selectedIds: ids.toSet());

  void clearSelection() => state = state.copyWith(selectedIds: const {});
}
