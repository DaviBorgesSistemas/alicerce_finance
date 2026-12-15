import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/load_error.dart';
import '../../../ui/score_gauge.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../../plano/plano_providers.dart';
import '../health_texts.dart';
import '../inicio_actions.dart';
import '../inicio_controller.dart';
import '../inicio_providers.dart';
import 'pillar_detail.dart';
import 'pillar_tabs.dart';

/// "Como estamos?" (SAU-01 a SAU-05): o velocímetro da nota geral à
/// esquerda; à direita, as abas dos pilares e o pilar aberto com as
/// mensagens. Em telas estreitas, um embaixo do outro.
class HealthCard extends ConsumerWidget {
  const HealthCard({super.key});

  static const _gaugeWidth = 290.0;
  static const _sideBySideMinWidth = 860.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(financialHealthProvider);
    final selected = ref.watch(selectedPillarProvider);
    return AppCard(
      child: switch (health) {
        AsyncError() => LoadError(
          message: 'Não foi possível calcular a saúde financeira.',
          onRetry: () => ref
            ..invalidate(budgetHistoryProvider)
            ..invalidate(categoriesProvider),
        ),
        AsyncData(:final value) => LayoutBuilder(
          builder: (context, constraints) {
            final gauge = _OverallScore(health: value);
            final body = _PillarsArea(
              health: value,
              selected: selected,
              onSelected: ref.read(selectedPillarProvider.notifier).select,
              onAction: InicioActions(context, ref).perform,
            );
            if (constraints.maxWidth < _sideBySideMinWidth) {
              return Column(spacing: 16, children: [gauge, body]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 24,
              children: [
                SizedBox(width: _gaugeWidth, child: gauge),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.only(left: 24),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: context.colors.line),
                      ),
                    ),
                    child: body,
                  ),
                ),
              ],
            );
          },
        ),
        _ => const SkeletonLines(count: 5, lineHeight: 48),
      },
    );
  }
}

/// A nota geral, com o aviso de que por enquanto só alguns pilares contam.
class _OverallScore extends StatelessWidget {
  const _OverallScore({required this.health});

  final FinancialHealth health;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final score = health.overallScore;
    final zone = score == null ? null : HealthZone.of(score);
    final scoredCount = health.scoredPillarCount;
    final note = switch (scoredCount) {
      0 => 'Informe a renda média no plano para calcular a nota.',
      final count when count < health.pillars.length =>
        'A nota considera só ${_scoredPillarNames()}. Complete os dados dos '
            'outros pilares para incluí-los.',
      _ => null,
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: ScoreGauge(
            score: score,
            caption: 'Saúde financeira',
            zoneLabel: zone?.label ?? 'Sem nota',
            zoneColor: zone?.colorIn(colors) ?? colors.muted,
          ),
        ),
        if (note != null)
          Text(
            note,
            textAlign: TextAlign.center,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }

  String _scoredPillarNames() => [
    for (final pillar in health.pillars)
      if (pillar is ScoredPillar) pillar.pillar.label,
  ].join(', ');
}

class _PillarsArea extends StatelessWidget {
  const _PillarsArea({
    required this.health,
    required this.selected,
    required this.onSelected,
    required this.onAction,
  });

  final FinancialHealth health;
  final HealthPillar selected;
  final ValueChanged<HealthPillar> onSelected;
  final ValueChanged<HealthAction> onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillarTabs(
          pillars: health.pillars,
          selected: selected,
          onSelected: onSelected,
        ),
        PillarDetail(
          assessment: health.pillars.firstWhere(
            (assessment) => assessment.pillar == selected,
          ),
          onAction: onAction,
        ),
      ],
    );
  }
}
