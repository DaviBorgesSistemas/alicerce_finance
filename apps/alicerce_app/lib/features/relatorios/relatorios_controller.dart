import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a tela Relatórios está mostrando: o período e, na tendência por
/// categoria, o lado (saídas ou entradas) e a ordem. Continua igual ao sair
/// e voltar para a tela.
@immutable
final class RelatoriosView {
  const RelatoriosView({
    this.range = ReportRange.sixMonths,
    this.trendSide = TrendSide.expenses,
    this.trendSort = TrendSort.total,
  });

  final ReportRange range;
  final TrendSide trendSide;
  final TrendSort trendSort;

  RelatoriosView copyWith({
    ReportRange? range,
    TrendSide? trendSide,
    TrendSort? trendSort,
  }) => RelatoriosView(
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

  void showRange(ReportRange range) => state = state.copyWith(range: range);

  void showTrendSide(TrendSide side) => state = state.copyWith(trendSide: side);

  void sortTrendBy(TrendSort sort) => state = state.copyWith(trendSort: sort);
}
