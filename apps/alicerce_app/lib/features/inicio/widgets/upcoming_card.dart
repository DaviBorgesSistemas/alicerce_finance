import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';

/// Lugar dos "Próximos vencimentos", que dependem da Agenda (próximo item
/// da Fase 2).
class UpcomingCard extends StatelessWidget {
  const UpcomingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      title: 'Próximos vencimentos',
      child: Row(
        spacing: 12,
        children: [
          Icon(LucideIcons.calendarClock, size: 20, color: colors.muted),
          Expanded(
            child: Text(
              'Faturas, contas e parcelas dos próximos 15 dias aparecem aqui '
              'quando a Agenda estiver pronta, ainda na Fase 2.',
              style: AppTypography.body().copyWith(color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
