import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/load_error.dart';
import '../../../ui/month_navigator.dart';
import '../../../ui/skeleton_lines.dart';
import '../agenda_controller.dart';
import '../agenda_providers.dart';
import 'agenda_calendar.dart';

/// O cartão do calendário: troca de mês, "Hoje", o filtro "Tudo / Só
/// vencimentos", a grade e a legenda.
class AgendaCalendarCard extends ConsumerWidget {
  const AgendaCalendarCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(agendaControllerProvider);
    final controller = ref.read(agendaControllerProvider.notifier);
    final agendaMonth = ref.watch(agendaMonthProvider);
    final today = ref.watch(todayProvider);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            spacing: 8,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  MonthNavigator(
                    month: view.month,
                    onPrevious: controller.showPreviousMonth,
                    onNext: controller.showNextMonth,
                  ),
                  if (!view.month.contains(today))
                    TextButton(
                      onPressed: controller.showToday,
                      child: const Text('Hoje'),
                    ),
                ],
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Tudo')),
                  ButtonSegment(value: true, label: Text('Só vencimentos')),
                ],
                selected: {view.isShowingOnlyDeadlines},
                showSelectedIcon: false,
                onSelectionChanged: (selection) => controller
                    .setShowingOnlyDeadlines(isShowing: selection.single),
              ),
            ],
          ),
          switch (agendaMonth) {
            AsyncError() => LoadError(
              message: 'Não foi possível carregar a agenda.',
              onRetry: () => retryAgenda(ref),
            ),
            AsyncData(:final value) => AgendaCalendar(
              month: value,
              today: today,
              selectedDay: view.selectedDay,
              isShowingOnlyDeadlines: view.isShowingOnlyDeadlines,
              onSelectDay: controller.selectDay,
            ),
            _ => const SkeletonLines(count: 5, lineHeight: 84),
          },
          _Legend(isShowingExpected: !view.isShowingOnlyDeadlines),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.isShowingExpected});

  final bool isShowingExpected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          _LegendItem(color: colors.positive, label: '+ Entradas do dia'),
          _LegendItem(color: colors.ink2, label: '− Saídas do dia'),
          _LegendItem(
            color: colors.forest3,
            label: 'Fatura (na cor do cartão)',
          ),
          if (isShowingExpected)
            _LegendItem(color: colors.faint, label: 'Recorrência prevista'),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(
          child: Text(
            label,
            style: AppTypography.small().copyWith(color: context.colors.muted),
          ),
        ),
      ],
    );
  }
}
