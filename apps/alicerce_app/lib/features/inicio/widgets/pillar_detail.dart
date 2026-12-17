import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/score_ring.dart';
import '../health_texts.dart';

/// O pilar aberto (SAU-04 e SAU-05): anel com a nota, nome da faixa e as
/// mensagens, cada uma com a ação que resolve.
class PillarDetail extends StatelessWidget {
  const PillarDetail({
    super.key,
    required this.assessment,
    required this.onAction,
  });

  final PillarAssessment assessment;
  final ValueChanged<HealthAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pillar = assessment.pillar;
    final (score, ringColor, title) = switch (assessment) {
      ScoredPillar(:final score, :final zone) => (
        score,
        zone.colorIn(colors),
        zone.label,
      ),
      PillarNeedsPlanIncome() => (null, colors.line2, 'Sem nota'),
      PillarNeedsAssets() => (null, colors.line2, 'Sem nota'),
      PillarNeedsRetirementSetup() => (null, colors.line2, 'Sem nota'),
    };
    final messages = switch (assessment) {
      ScoredPillar(:final messages) => messages,
      PillarNeedsPlanIncome(:final messages) => messages,
      PillarNeedsAssets() ||
      PillarNeedsRetirementSetup() => const <HealthMessage>[],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.only(top: 16, bottom: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            spacing: 14,
            children: [
              ScoreRing(score: score, color: ringColor),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pillar.label,
                      style: AppTypography.small(
                        weight: FontWeight.w600,
                      ).copyWith(color: colors.muted),
                    ),
                    Text(title, style: AppTypography.figure(size: 20)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (assessment is PillarNeedsPlanIncome)
              _MessageTile(
                level: HealthMessageLevel.warning,
                text: const HealthMessageText(
                  before: 'Para calcular esta nota, informe a renda média no ',
                  highlight: 'plano',
                  after: '.',
                  action: HealthAction.openPlan,
                ),
                onAction: onAction,
              ),
            if (assessment is PillarNeedsAssets)
              _MessageTile(
                level: HealthMessageLevel.warning,
                text: const HealthMessageText(
                  before: '',
                  highlight: 'Cadastre contas com saldo, investimentos ou bens',
                  after: ' para medir a solidez do patrimônio.',
                  action: HealthAction.registerAssets,
                ),
                onAction: onAction,
              ),
            if (assessment case PillarNeedsRetirementSetup(:final missing))
              _MessageTile(
                level: HealthMessageLevel.warning,
                text: HealthMessageText.ofRetirementSetup(missing),
                onAction: onAction,
              ),
            for (final message in messages)
              _MessageTile(
                level: message.level,
                text: HealthMessageText.of(message),
                onAction: onAction,
              ),
          ],
        ),
      ],
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({
    required this.level,
    required this.text,
    required this.onAction,
  });

  final HealthMessageLevel level;
  final HealthMessageText text;
  final ValueChanged<HealthAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, color, spokenLevel) = switch (level) {
      HealthMessageLevel.good => (LucideIcons.check, colors.positive, 'Bom'),
      HealthMessageLevel.warning => (
        LucideIcons.triangleAlert,
        colors.warning,
        'Atenção',
      ),
      HealthMessageLevel.bad => (
        LucideIcons.circleAlert,
        colors.negative,
        'Problema',
      ),
    };
    final action = text.action;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 17,
              color: color,
              semanticLabel: spokenLevel,
            ),
          ),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 8,
              children: [
                // Em largura estreita o botão desce para a linha de baixo.
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 180),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: text.before),
                        TextSpan(
                          text: text.highlight,
                          style: AppTypography.body(
                            weight: FontWeight.w700,
                          ).copyWith(color: colors.ink),
                        ),
                        TextSpan(text: text.after),
                      ],
                    ),
                    style: AppTypography.body().copyWith(color: colors.ink2),
                  ),
                ),
                if (action != null)
                  OutlinedButton(
                    onPressed: () => onAction(action),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(action.label),
                        const Icon(LucideIcons.chevronRight, size: 15),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
