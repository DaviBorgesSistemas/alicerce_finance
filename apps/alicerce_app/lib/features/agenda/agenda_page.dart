import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import 'agenda_providers.dart';
import 'widgets/agenda_calendar_card.dart';
import 'widgets/agenda_kpis.dart';
import 'widgets/day_detail_card.dart';
import 'widgets/upcoming_events_card.dart';
import '../../app/theme/screen_size.dart';

/// Agenda: "o que vence e o que já passou no mês?". Indicadores do mês no
/// topo; o calendário à esquerda e, à direita, o dia escolhido e os
/// próximos 30 dias.
///
/// Em telas largas, duas colunas (proporção do protótipo, 1,55 : 1); nas
/// estreitas, uma embaixo da outra.
class AgendaPage extends ConsumerWidget {
  const AgendaPage({super.key});

  static const _mainColumnFlex = 155;
  static const _sideColumnFlex = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agendaMonth = ref.watch(agendaMonthProvider).value;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth - 2 * context.pagePadding >=
            AppSizes.twoColumnsMinWidth;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.pagePadding,
            4,
            context.pagePadding,
            48,
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.gridGap,
                children: [
                  AgendaKpis(month: agendaMonth),
                  if (isWide)
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSizes.gridGap,
                      children: [
                        Expanded(
                          flex: _mainColumnFlex,
                          child: AgendaCalendarCard(),
                        ),
                        Expanded(
                          flex: _sideColumnFlex,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSizes.gridGap,
                            children: [DayDetailCard(), UpcomingEventsCard()],
                          ),
                        ),
                      ],
                    )
                  else ...const [
                    AgendaCalendarCard(),
                    DayDetailCard(),
                    UpcomingEventsCard(),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
