import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/link_button.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../agenda/agenda_actions.dart';
import '../../agenda/agenda_providers.dart';
import '../../agenda/widgets/agenda_event_row.dart';
import '../inicio_actions.dart';

/// "Próximos vencimentos": as faturas atrasadas e os cinco primeiros
/// compromissos dos próximos 15 dias (vencimentos e previstos). Clicar faz o
/// mesmo que na Agenda.
class UpcomingCard extends ConsumerWidget {
  const UpcomingCard({super.key});

  static const days = 15;
  static const _maxItems = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcoming = ref.watch(upcomingEventsProvider(days));
    final today = ref.watch(todayProvider);
    final labels = ref.watch(agendaLabelsProvider);
    final agendaActions = AgendaActions(context, ref);

    return AppCard(
      title: 'Próximos vencimentos',
      trailing: LinkButton(
        label: 'Agenda',
        onPressed: () => InicioActions(context, ref).goTo(Destination.agenda),
      ),
      child: switch (upcoming) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar os vencimentos.',
          onRetry: () => retryAgenda(ref),
        ),
        AsyncData(:final value) when value.isEmpty => Text(
          'Nada vence nos próximos $days dias.',
          style: AppTypography.body().copyWith(color: context.colors.muted),
        ),
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final event in value.take(_maxItems))
              AgendaEventItem(
                event: event,
                today: today,
                labels: labels,
                describesWhen: true,
                leading: _DateChip(
                  date: event.date,
                  isSoon: _isSoon(event.date, today),
                ),
                onTap: () => agendaActions.openEvent(event),
              ),
          ],
        ),
        _ => const SkeletonLines(count: 5, lineHeight: 44),
      },
    );
  }

  /// Até depois de amanhã (ou já vencido): o chip da data chama a atenção.
  static bool _isSoon(DateTime date, DateTime today) =>
      !date.isAfter(DateTime(today.year, today.month, today.day + 2));
}

/// A data num quadradinho (`.date-chip` do protótipo): o dia grande e o mês
/// abreviado.
class _DateChip extends StatelessWidget {
  const _DateChip({required this.date, required this.isSoon});

  final DateTime date;
  final bool isSoon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: isSoon ? colors.warning.withValues(alpha: 0.1) : colors.surface2,
        border: Border.all(
          color: isSoon ? colors.warning.withValues(alpha: 0.35) : colors.line,
        ),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${date.day}',
            style: AppTypography.number(
              size: 15,
              weight: FontWeight.w600,
            ).copyWith(color: colors.ink, height: 1.1),
          ),
          Text(
            Formatters.monthAbbreviation(date).toUpperCase(),
            style: AppTypography.small(
              weight: FontWeight.w700,
            ).copyWith(color: colors.muted, fontSize: 12, height: 1.1),
          ),
        ],
      ),
    );
  }
}
