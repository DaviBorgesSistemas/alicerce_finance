import 'package:material_ui/material_ui.dart';

import '../../app/navigation/destinations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_sizes.dart';
import '../../app/theme/app_typography.dart';
import '../../ui/app_card.dart';
import '../../app/theme/screen_size.dart';

/// Lugar das telas que ainda não foram construídas: diz o que a tela vai
/// mostrar e em que fase do roadmap ela chega.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.topLeft,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.pagePadding,
          4,
          context.pagePadding,
          48,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.limeSoft,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  ),
                  child: Icon(destination.icon, color: colors.forest2),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        '${destination.title} chega na Fase '
                        '${destination.arrivesInPhase}',
                        style: AppTypography.cardTitle().copyWith(
                          color: colors.ink,
                        ),
                      ),
                      Text(
                        '${destination.subtitle}. Esta tela ainda está em '
                        'construção.',
                        style: AppTypography.body().copyWith(
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
