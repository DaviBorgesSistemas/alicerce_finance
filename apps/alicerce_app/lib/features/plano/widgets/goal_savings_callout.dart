import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';

/// "Ao cumprir as metas, vocês economizam…" (PLA-08): quanto o plano de
/// hoje deixa de gastar por mês e por ano. Sem meta menor que a média,
/// explica como passar a economizar.
class GoalSavingsCallout extends StatelessWidget {
  const GoalSavingsCallout({super.key, required this.summary});

  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasSavings = summary.goalSavings.isPositive;
    final strong = AppTypography.body(
      weight: FontWeight.w700,
    ).copyWith(color: colors.forest3);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.limeSoft,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.forest3.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasSavings ? LucideIcons.piggyBank : LucideIcons.target,
              size: 18,
              color: colors.forest3,
            ),
          ),
          Expanded(
            child: Text.rich(
              hasSavings
                  ? TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Ao cumprir as metas, vocês economizam ',
                        ),
                        TextSpan(
                          text: Formatters.money(summary.goalSavings),
                          style: strong,
                        ),
                        const TextSpan(text: ' por mês, '),
                        TextSpan(
                          text: Formatters.money(summary.annualGoalSavings),
                          style: strong,
                        ),
                        const TextSpan(text: ' no ano.'),
                      ],
                    )
                  : const TextSpan(
                      text:
                          'Para economizar, defina metas menores que a média '
                          'nas categorias de gasto.',
                    ),
              style: AppTypography.body().copyWith(color: colors.ink2),
            ),
          ),
        ],
      ),
    );
  }
}
