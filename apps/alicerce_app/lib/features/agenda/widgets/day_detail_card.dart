import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/skeleton_lines.dart';
import '../agenda_actions.dart';
import '../agenda_controller.dart';
import '../agenda_providers.dart';
import 'agenda_event_row.dart';

/// O dia escolhido no calendário: o que foi lançado nele e o que vai
/// acontecer. "Lançar" abre um lançamento novo com a data do dia.
class DayDetailCard extends ConsumerWidget {
  const DayDetailCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDay = ref.watch(
      agendaControllerProvider.select((view) => view.selectedDay),
    );
    final agendaMonth = ref.watch(agendaMonthProvider).value;
    final today = ref.watch(todayProvider);
    final labels = ref.watch(agendaLabelsProvider);
    final actions = AgendaActions(context, ref);

    return AppCard(
      title: Formatters.weekdayAndDay(selectedDay),
      trailing: OutlinedButton.icon(
        onPressed: () => actions.newTransactionOn(selectedDay),
        icon: const Icon(LucideIcons.plus, size: 15),
        label: const Text('Lançar'),
      ),
      child: agendaMonth == null
          ? const SkeletonLines(count: 2, lineHeight: 44)
          : _DayContent(
              transactions: agendaMonth.dayOf(selectedDay).transactions,
              events: agendaMonth.dayOf(selectedDay).events,
              today: today,
              labels: labels,
              actions: actions,
            ),
    );
  }
}

class _DayContent extends StatelessWidget {
  const _DayContent({
    required this.transactions,
    required this.events,
    required this.today,
    required this.labels,
    required this.actions,
  });

  final List<Transaction> transactions;
  final List<AgendaEvent> events;
  final DateTime today;
  final AgendaLabels labels;
  final AgendaActions actions;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty && events.isEmpty) {
      return Text(
        'Nada lançado nem previsto para este dia.',
        style: AppTypography.body().copyWith(color: context.colors.muted),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final transaction in transactions)
          _TransactionItem(
            transaction: transaction,
            labels: labels,
            onTap: () => actions.openTransaction(transaction),
          ),
        for (final event in events)
          AgendaEventItem(
            event: event,
            today: today,
            labels: labels,
            onTap: () => actions.openEvent(event),
          ),
      ],
    );
  }
}

class _TransactionItem extends StatelessWidget {
  const _TransactionItem({
    required this.transaction,
    required this.labels,
    required this.onTap,
  });

  final Transaction transaction;
  final AgendaLabels labels;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meansLabel = labels.means[transaction.means.id] ?? '';
    final subtitle = ['Lançado', if (meansLabel.isNotEmpty) meansLabel];
    return AgendaEventRow(
      leading: CategoryBubble(
        category: labels.categories[transaction.categoryId],
        size: 30,
      ),
      title: transaction.title,
      subtitle: subtitle.join(' · '),
      semanticsLabel: [
        transaction.title,
        ...subtitle,
        Formatters.money(transaction.amount),
      ].join(', '),
      amount: transaction.amount,
      onTap: onTap,
    );
  }
}
