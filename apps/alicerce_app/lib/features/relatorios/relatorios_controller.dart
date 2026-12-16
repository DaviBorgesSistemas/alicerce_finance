import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As duas visões da tela Relatórios.
enum ReportTab {
  /// Os últimos meses: fluxo de caixa e tendências.
  period,

  /// Um ano civil, base para o imposto de renda.
  annual,
}

/// O que a tela Relatórios está mostrando: a aba, o período (ou o ano) e, na
/// tendência por categoria, o lado (saídas ou entradas) e a ordem. Continua
/// igual ao sair e voltar para a tela.
@immutable
final class RelatoriosView {
  const RelatoriosView({
    this.tab = ReportTab.period,
    this.year,
    this.range = ReportRange.sixMonths,
    this.trendSide = TrendSide.expenses,
    this.trendSort = TrendSort.total,
  });

  final ReportTab tab;

  /// O ano da aba anual; `null` = o ano de hoje.
  final int? year;
  final ReportRange range;
  final TrendSide trendSide;
  final TrendSort trendSort;

  RelatoriosView copyWith({
    ReportTab? tab,
    int? year,
    ReportRange? range,
    TrendSide? trendSide,
    TrendSort? trendSort,
  }) => RelatoriosView(
    tab: tab ?? this.tab,
    year: year ?? this.year,
    range: range ?? this.range,
    trendSide: trendSide ?? this.trendSide,
    trendSort: trendSort ?? this.trendSort,
  );
}

final relatoriosControllerProvider =
    NotifierProvider<RelatoriosController, RelatoriosView>(
      RelatoriosController.new,
    );

/// Muda o que a tela Relatórios mostra. Não grava nada.
class RelatoriosController extends Notifier<RelatoriosView> {
  @override
  RelatoriosView build() => const RelatoriosView();

  void showTab(ReportTab tab) => state = state.copyWith(tab: tab);

  void showYear(int year) => state = state.copyWith(year: year);

  void showRange(ReportRange range) => state = state.copyWith(range: range);

  void showTrendSide(TrendSide side) => state = state.copyWith(trendSide: side);

  void sortTrendBy(TrendSort sort) => state = state.copyWith(trendSort: sort);
}
