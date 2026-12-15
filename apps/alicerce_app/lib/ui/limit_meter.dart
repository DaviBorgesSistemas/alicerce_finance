import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'format/formatters.dart';

/// Barra do limite do cartão: verde até 50%, amarela acima de 50% e
/// vermelha acima de 80%. O percentual e o texto dizem o mesmo que a cor,
/// para quem não distingue cores.
class LimitMeter extends StatelessWidget {
  const LimitMeter({super.key, required this.usage});

  final CardUsage usage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = switch (usage.level) {
      LimitUsageLevel.normal => colors.positive,
      LimitUsageLevel.attention => colors.warning,
      LimitUsageLevel.critical => colors.negative,
    };
    final summary =
        '${usage.usedPercent}% do limite em uso, '
        '${Formatters.money(usage.available)} disponível';
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: (usage.usedPercent / 100).clamp(0.0, 1.0),
              color: color,
              backgroundColor: colors.surface3,
            ),
          ),
          Text(
            '${usage.usedPercent}% em uso · '
            '${Formatters.money(usage.available)} disponível',
            style: AppTypography.small().copyWith(
              color: usage.level == LimitUsageLevel.normal
                  ? colors.muted
                  : color,
              fontWeight: usage.level == LimitUsageLevel.normal
                  ? FontWeight.w400
                  : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
