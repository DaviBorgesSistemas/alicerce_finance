import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import '../backup/widgets/backup_reminder_card.dart';
import '../patrimonio/patrimonio_providers.dart';
import 'widgets/health_card.dart';
import 'widgets/month_goals_card.dart';
import 'widgets/quick_cards.dart';
import 'widgets/recent_transactions_card.dart';
import 'widgets/upcoming_card.dart';
import '../../app/theme/screen_size.dart';

/// Início: "como estamos?". A nota de saúde financeira com os pilares e os
/// alertas, os cartões rápidos do mês e três listas curtas: próximos
/// vencimentos, últimos lançamentos e metas do mês.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  /// Abaixo disso, as três listas ficam uma embaixo da outra.
  static const _threeListsMinWidth = 1000.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantém a fotografia mensal do patrimônio em dia.
    ref.watch(netWorthSnapshotKeeperProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth - 2 * context.pagePadding;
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
                  const BackupReminderCard(),
                  const HealthCard(),
                  const QuickCards(),
                  if (contentWidth >= _threeListsMinWidth)
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSizes.gridGap,
                      children: [
                        Expanded(child: UpcomingCard()),
                        Expanded(child: RecentTransactionsCard()),
                        Expanded(child: MonthGoalsCard()),
                      ],
                    )
                  else ...const [
                    UpcomingCard(),
                    RecentTransactionsCard(),
                    MonthGoalsCard(),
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
