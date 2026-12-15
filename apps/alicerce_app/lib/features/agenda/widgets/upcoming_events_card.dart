import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../agenda_actions.dart';
import '../agenda_controller.dart';
import '../agenda_event_texts.dart';
import '../agenda_providers.dart';
import 'agenda_event_row.dart';

/// "Próximos 30 dias": as faturas atrasadas e os compromissos que vêm, por
/// data. Mostra os primeiros e, se houver mais, "Ver todos".
class UpcomingEventsCard extends ConsumerWidget {
  const UpcomingEventsCard({super.key});

  static const days = 30;
  static const _collapsedCount = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(agendaControllerProvider);
    final upcoming = ref.watch(upcomingEventsProvider(days));
    final visible = upcoming.whenData(
      (events) => [
        for (final event in events)
          if (!view.isShowingOnlyDeadlines || event.isDeadline) event,
      ],
    );

    return AppCard(
      title: 'Próximos $days dias',
      trailing: switch (visible) {
        AsyncData(:final value) when value.isNotEmpty => _Total(events: value),
        _ => null,
      },
      child: switch (visible) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar os próximos compromissos.',
          onRetry: () => retryAgenda(ref),
        ),
        AsyncData(:final value) when value.isEmpty => Text(
          'Nenhum compromisso nos próximos $days dias.',
          style: AppTypography.body().copyWith(color: context.colors.muted),
        ),
        AsyncData(:final value) => _UpcomingList(
          events: view.isShowingAllUpcoming
              ? value
              : value.take(_collapsedCount).toList(),
          totalCount: value.length,
          canCollapse: value.length > _collapsedCount,
          isShowingAll: view.isShowingAllUpcoming,
          onToggleShowingAll: ref
              .read(agendaControllerProvider.notifier)
              .toggleShowingAllUpcoming,
        ),
        _ => const SkeletonLines(count: 4, lineHeight: 44),
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.events});

  final List<AgendaEvent> events;

  @override
  Widget build(BuildContext context) {
    final total = Money.sum(events.map((event) => event.amount ?? Money.zero));
    return Tooltip(
      message: 'Soma dos valores previstos',
      child: Semantics(
        label: 'Soma dos valores previstos: ${Formatters.money(total)}',
        excludeSemantics: true,
        child: MoneyText(total, size: 13, tone: MoneyTone.signed),
      ),
    );
  }
}

class _UpcomingList extends ConsumerWidget {
  const _UpcomingList({
    required this.events,
    required this.totalCount,
    required this.canCollapse,
    required this.isShowingAll,
    required this.onToggleShowingAll,
  });

  final List<AgendaEvent> events;
  final int totalCount;
  final bool canCollapse;
  final bool isShowingAll;
  final VoidCallback onToggleShowingAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final labels = ref.watch(agendaLabelsProvider);
    final actions = AgendaActions(context, ref);

    final children = <Widget>[];
    String? lastHeading;
    for (final event in events) {
      final heading = _headingOf(event, today);
      if (heading != lastHeading) {
        children.add(_DateHeading(text: heading, isFirst: lastHeading == null));
        lastHeading = heading;
      }
      children.add(
        AgendaEventItem(
          event: event,
          today: today,
          labels: labels,
          onTap: () => actions.openEvent(event),
        ),
      );
    }
    if (canCollapse) {
      children.add(
        TextButton(
          onPressed: onToggleShowingAll,
          child: Text(
            isShowingAll ? 'Mostrar menos' : 'Ver todos os $totalCount',
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  /// "Atrasadas" para as faturas vencidas; senão o dia: "seg 15/12 · hoje".
  static String _headingOf(AgendaEvent event, DateTime today) {
    if (event.date.isBefore(today)) return 'Atrasadas';
    final when = AgendaEventTexts.whenFrom(event.date, today);
    final relative = when == 'hoje' || when == 'amanhã' ? ' · $when' : '';
    return '${Formatters.shortWeekdayAndDate(event.date)}$relative';
  }
}

class _DateHeading extends StatelessWidget {
  const _DateHeading({required this.text, required this.isFirst});

  final String text;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 0 : 10, bottom: 2),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: AppTypography.overline().copyWith(
            color: context.colors.muted,
            fontSize: 12,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}
