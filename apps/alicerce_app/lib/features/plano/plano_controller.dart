import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// O que a tela Plano está mostrando nas metas: mês, período e ordem.
/// Continua igual ao sair e voltar para a tela.
@immutable
final class PlanoView {
  const PlanoView({
    required this.month,
    required this.currentMonth,
    this.period = PlanPeriod.monthly,
    this.sort = GoalSort.average,
  });

  /// Mês das metas (no período anual, o ano dele).
  final Month month;

  /// O mês de hoje: o único em que o plano é gravado (ADR 0012).
  final Month currentMonth;
  final PlanPeriod period;
  final GoalSort sort;

  /// Meses passados são só para leitura; no período anual, o ano todo é
  /// passado só quando acabou.
  bool get isReadOnly => switch (period) {
    PlanPeriod.monthly => month.isBefore(currentMonth),
    PlanPeriod.annual => month.year < currentMonth.year,
  };

  PlanoView copyWith({Month? month, PlanPeriod? period, GoalSort? sort}) =>
      PlanoView(
        month: month ?? this.month,
        currentMonth: currentMonth,
        period: period ?? this.period,
        sort: sort ?? this.sort,
      );
}

final planoControllerProvider = NotifierProvider<PlanoController, PlanoView>(
  PlanoController.new,
);

/// Muda o que a tela Plano mostra. Não grava nada.
class PlanoController extends Notifier<PlanoView> {
  @override
  PlanoView build() {
    final today = Month.of(ref.read(clockProvider)());
    return PlanoView(month: today, currentMonth: today);
  }

  /// No período anual, as setas andam um ano.
  void showPrevious() => _shiftBy(-1);

  void showNext() => _shiftBy(1);

  void showPeriod(PlanPeriod period) => state = state.copyWith(period: period);

  /// Passa para a próxima ordem: maior média, maior meta, maior gasto, nome.
  void showNextSort() {
    const order = GoalSort.values;
    state = state.copyWith(
      sort: order[(order.indexOf(state.sort) + 1) % order.length],
    );
  }

  void _shiftBy(int steps) {
    final monthsPerStep = state.period == PlanPeriod.annual ? 12 : 1;
    state = state.copyWith(month: state.month.plus(steps * monthsPerStep));
  }
}
