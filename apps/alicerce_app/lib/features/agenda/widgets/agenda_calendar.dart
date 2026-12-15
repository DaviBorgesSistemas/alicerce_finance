import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../agenda_month.dart';
import 'calendar_day_cell.dart';

/// A grade do mês, de domingo a sábado (como o protótipo). As setas do
/// teclado andam entre os dias e `Enter` escolhe.
class AgendaCalendar extends StatelessWidget {
  const AgendaCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.selectedDay,
    required this.isShowingOnlyDeadlines,
    required this.onSelectDay,
  });

  final AgendaMonth month;
  final DateTime today;
  final DateTime selectedDay;
  final bool isShowingOnlyDeadlines;
  final ValueChanged<DateTime> onSelectDay;

  static const _weekdayLabels = [
    'dom',
    'seg',
    'ter',
    'qua',
    'qui',
    'sex',
    'sáb',
  ];
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      child: Column(
        spacing: _gap,
        children: [
          const _WeekdayHeader(labels: _weekdayLabels),
          for (final week in _weeksOf(month.month))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: _gap,
              children: [
                for (final date in week)
                  Expanded(
                    child: date == null
                        ? const SizedBox.shrink()
                        : _cellFor(date),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cellFor(DateTime date) {
    final day = month.dayOf(date);
    return CalendarDayCell(
      day: day,
      events: [
        for (final event in day.events)
          if (!isShowingOnlyDeadlines || event.isDeadline) event,
      ],
      isToday: date == today,
      isSelected: date == selectedDay,
      isPast: date.isBefore(today),
      onTap: () => onSelectDay(date),
    );
  }

  /// As semanas do mês, com `null` nos dias de fora (antes do dia 1 e
  /// depois do último).
  static List<List<DateTime?>> _weeksOf(Month month) {
    // DateTime.weekday vai de 1 (segunda) a 7 (domingo); a semana aqui
    // começa no domingo.
    final leadingBlanks = month.firstDay.weekday % DateTime.daysPerWeek;
    final cells = <DateTime?>[
      for (var blank = 0; blank < leadingBlanks; blank++) null,
      for (var day = 1; day <= month.dayCount; day++)
        DateTime(month.year, month.month, day),
    ];
    while (cells.length % DateTime.daysPerWeek != 0) {
      cells.add(null);
    }
    return [
      for (var start = 0; start < cells.length; start += DateTime.daysPerWeek)
        cells.sublist(start, start + DateTime.daysPerWeek),
    ];
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        spacing: AgendaCalendar._gap,
        children: [
          for (final label in labels)
            Expanded(
              child: Text(
                label.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppTypography.overline().copyWith(
                  color: context.colors.muted,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
