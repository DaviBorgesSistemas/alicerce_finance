import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/callout.dart';
import '../../../ui/format/formatters.dart';

/// A resposta do simulador em uma frase (FUT-05): quanto investir por mês
/// para chegar à aposentadoria ideal e, se há investimento mensal, onde ele
/// leva.
class RetirementCallout extends StatelessWidget {
  const RetirementCallout({super.key, required this.projection});

  final RetirementProjection projection;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Callout(
      icon: LucideIcons.umbrella,
      accent: colors.forest3,
      message: TextSpan(children: _spans(colors)),
    );
  }

  List<InlineSpan> _spans(AppColors colors) {
    final plan = projection.plan;
    if (plan.desiredIncome.isZero) {
      return const [
        TextSpan(
          text:
              'Informe a renda desejada na aposentadoria para calcular '
              'quanto investir.',
        ),
      ];
    }
    if (!projection.hasGoal) {
      return const [
        TextSpan(
          text:
              'As outras fontes de renda já cobrem a renda desejada: não é '
              'preciso acumular patrimônio para se aposentar.',
        ),
      ];
    }
    final needed = _bold(Formatters.money(projection.requiredCapital));
    return [
      if (projection.requiredMonthlyContribution.isPositive) ...[
        const TextSpan(text: 'Vocês precisam investir '),
        _bold(
          '${Formatters.money(projection.requiredMonthlyContribution)}/mês',
        ),
        const TextSpan(text: ' para chegar à aposentadoria ideal com '),
        needed,
        const TextSpan(text: ' acumulados.'),
      ] else ...[
        const TextSpan(
          text:
              'O patrimônio atual já é suficiente para a aposentadoria ideal de ',
        ),
        needed,
        const TextSpan(text: '.'),
      ],
      if (plan.monthlyContribution.isPositive)
        TextSpan(
          text:
              '\nCom ${Formatters.money(plan.monthlyContribution)}/mês, vocês '
              'chegarão aos ${plan.retireAge} com '
              '${Formatters.money(projection.projectedAtRetirement)} '
              '(${Formatters.percent(projection.fundedRatio)} do ideal).',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
    ];
  }

  TextSpan _bold(String text) => TextSpan(
    text: text,
    style: AppTypography.body(weight: FontWeight.w700),
  );
}
