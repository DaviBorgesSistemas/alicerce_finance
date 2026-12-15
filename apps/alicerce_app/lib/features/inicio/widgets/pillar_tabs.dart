import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../health_texts.dart';

/// As abas dos quatro pilares (SAU-03): ícone, nome, nota e uma barrinha.
/// Um ponto vermelho, também dito em texto para leitores de tela, marca o
/// pilar com alerta.
class PillarTabs extends StatelessWidget {
  const PillarTabs({
    super.key,
    required this.pillars,
    required this.selected,
    required this.onSelected,
  });

  final List<PillarAssessment> pillars;
  final HealthPillar selected;
  final ValueChanged<HealthPillar> onSelected;

  static const _narrowWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      for (final assessment in pillars)
        _PillarTab(
          assessment: assessment,
          isSelected: assessment.pillar == selected,
          onTap: () => onSelected(assessment.pillar),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth < _narrowWidth ? 2 : 4;
        return Column(
          spacing: 10,
          children: [
            for (var start = 0; start < tabs.length; start += perRow)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    for (final tab in tabs.skip(start).take(perRow))
                      Expanded(child: tab),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PillarTab extends StatelessWidget {
  const _PillarTab({
    required this.assessment,
    required this.isSelected,
    required this.onTap,
  });

  final PillarAssessment assessment;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pillar = assessment.pillar;
    final (score, hasAlert, statusText) = switch (assessment) {
      ScoredPillar(:final score, :final hasAlert, :final zone) => (
        score,
        hasAlert,
        'nota $score de 100, ${zone.label}',
      ),
      PillarNeedsPlanIncome() => (0, true, 'sem nota: falta a renda no plano'),
      PillarNeedsAssets() => (0, true, 'sem nota: falta cadastrar ativos'),
      PillarNeedsRetirementSetup(:final missing) => (
        0,
        true,
        switch (missing) {
          RetirementSetupStep.birthDate =>
            'sem nota: falta a data de nascimento',
          RetirementSetupStep.desiredIncome =>
            'sem nota: falta a renda desejada na aposentadoria',
        },
      ),
    };
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${pillar.label}, $statusText${hasAlert ? ', tem alerta' : ''}',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.limeSoft : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isSelected ? colors.forest3 : colors.line,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                _TabHeader(icon: pillar.icon, hasAlert: hasAlert),
                Text(
                  pillar.label,
                  maxLines: 2,
                  style: AppTypography.small(
                    weight: FontWeight.w700,
                  ).copyWith(color: colors.ink2, height: 1.25),
                ),
                const Spacer(),
                _TabScore(assessment: assessment),
                _ScoreBar(fraction: score / 100),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícone do pilar e, se houver alerta, o ponto vermelho.
class _TabHeader extends StatelessWidget {
  const _TabHeader({required this.icon, required this.hasAlert});

  final IconData icon;
  final bool hasAlert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: colors.forest3.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: colors.forest3),
        ),
        const Spacer(),
        if (hasAlert)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.negative,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

/// "82/100", ou "—/100" no pilar sem nota.
class _TabScore extends StatelessWidget {
  const _TabScore({required this.assessment});

  final PillarAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final (scoreText, suffix) = switch (assessment) {
      ScoredPillar(:final score) => ('$score', '/100'),
      PillarNeedsPlanIncome() => ('—', '/100'),
      PillarNeedsAssets() => ('—', '/100'),
      PillarNeedsRetirementSetup() => ('—', '/100'),
    };
    return Text.rich(
      TextSpan(
        text: scoreText,
        children: [
          TextSpan(
            text: suffix,
            style: AppTypography.small().copyWith(
              color: context.colors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      style: AppTypography.figure(size: 21),
    );
  }
}

/// Barrinha da nota: trilho claro e preenchimento na cor da marca.
class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 5,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: colors.line)),
            FractionallySizedBox(
              widthFactor: fraction.clamp(0, 1),
              child: ColoredBox(color: colors.forest3),
            ),
          ],
        ),
      ),
    );
  }
}
