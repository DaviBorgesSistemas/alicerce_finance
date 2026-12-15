import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/progress_bar.dart';

/// Uma barra de objetivo: nome, "R$ alocado de R$ meta", a barra e o
/// percentual escrito. Sem meta, diz só o que está alocado.
class GoalBar extends StatelessWidget {
  const GoalBar({
    super.key,
    required this.label,
    required this.progress,
    required this.color,
    this.hint,
  });

  final String label;

  /// Complemento do nome em tom discreto: "1–2 anos".
  final String? hint;
  final GoalProgress progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ratio = progress.ratio;
    final hint = this.hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: label,
                  style: AppTypography.small(
                    weight: FontWeight.w600,
                  ).copyWith(color: colors.ink2),
                  children: [
                    if (hint != null)
                      TextSpan(
                        text: '  $hint',
                        style: AppTypography.small().copyWith(
                          color: colors.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                text: Formatters.money(progress.current),
                style: AppTypography.number(
                  size: 13,
                  weight: FontWeight.w700,
                ).copyWith(color: colors.ink),
                children: [
                  if (progress.hasTarget)
                    TextSpan(
                      text: '  de ${Formatters.money(progress.target)}',
                      style: AppTypography.number(
                        size: 12,
                      ).copyWith(color: colors.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
        ProgressBar(ratio: ratio ?? 0, color: color),
        Text(
          ratio == null
              ? 'Sem meta para comparar'
              : '${Formatters.percent(ratio)} alocado',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
      ],
    );
  }
}
