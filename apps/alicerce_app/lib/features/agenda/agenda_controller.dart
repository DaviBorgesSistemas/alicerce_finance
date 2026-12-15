import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// O que a Agenda está mostrando: o mês do calendário, o dia escolhido e
/// os filtros. Continua igual ao sair e voltar para a tela.
@immutable
final class AgendaView {
  const AgendaView({
    required this.month,
    required this.selectedDay,
    this.isShowingOnlyDeadlines = false,
    this.isShowingAllUpcoming = false,
  });

  final Month month;
  final DateTime selectedDay;

  /// "Só vencimentos": esconde os lançamentos previstos.
  final bool isShowingOnlyDeadlines;

  /// "Ver todos" nos próximos 30 dias (senão, só os primeiros).
  final bool isShowingAllUpcoming;

  AgendaView copyWith({
    Month? month,
    DateTime? selectedDay,
    bool? isShowingOnlyDeadlines,
    bool? isShowingAllUpcoming,
  }) => AgendaView(
    month: month ?? this.month,
    selectedDay: selectedDay ?? this.selectedDay,
    isShowingOnlyDeadlines:
        isShowingOnlyDeadlines ?? this.isShowingOnlyDeadlines,
    isShowingAllUpcoming: isShowingAllUpcoming ?? this.isShowingAllUpcoming,
  );
}

final agendaControllerProvider = NotifierProvider<AgendaController, AgendaView>(
  AgendaController.new,
);

/// Muda o que a Agenda mostra. Não grava nada.
class AgendaController extends Notifier<AgendaView> {
  @override
  AgendaView build() {
    final today = _today;
    return AgendaView(month: Month.of(today), selectedDay: today);
  }

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  void showPreviousMonth() => _showMonth(state.month.previous);

  void showNextMonth() => _showMonth(state.month.next);

  /// Volta para o mês de hoje, com hoje escolhido.
  void showToday() {
    final today = _today;
    state = state.copyWith(month: Month.of(today), selectedDay: today);
  }

  void selectDay(DateTime day) =>
      state = state.copyWith(selectedDay: dateOnly(day));

  void setShowingOnlyDeadlines({required bool isShowing}) =>
      state = state.copyWith(isShowingOnlyDeadlines: isShowing);

  void toggleShowingAllUpcoming() =>
      state = state.copyWith(isShowingAllUpcoming: !state.isShowingAllUpcoming);

  /// No mês de hoje, o dia escolhido é hoje; nos outros, o dia 1.
  void _showMonth(Month month) {
    final today = _today;
    state = state.copyWith(
      month: month,
      selectedDay: month.contains(today) ? today : month.firstDay,
    );
  }
}
