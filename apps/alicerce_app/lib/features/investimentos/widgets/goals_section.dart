import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/link_button.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../plano/plano_providers.dart';
import '../investimentos_providers.dart';
import 'goal_bar.dart';

/// Os três objetivos da carteira (INV-04 a INV-06): reserva de emergência,
/// projetos de vida e independência financeira, cada um com quanto está
/// alocado.
///
/// A meta de cada prazo dos projetos é a soma do valor necessário dos
/// projetos ativos da tela Futuro (INV-05); o alocado é o que está nos
/// ativos da carteira com aquele objetivo. A independência mostra só o
/// valor alocado, até o simulador de aposentadoria existir.
class GoalsSection extends ConsumerWidget {
  const GoalsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    return switch (portfolio) {
      AsyncError() => LoadError(
        message: 'Não foi possível carregar os objetivos.',
        onRetry: () => ref.invalidate(investmentsProvider),
      ),
      AsyncData(:final value) => _Goals(portfolio: value),
      _ => const SkeletonLines(count: 1, lineHeight: 180),
    };
  }
}

class _Goals extends StatelessWidget {
  const _Goals({required this.portfolio});

  final InvestmentPortfolio portfolio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        final cards = [
          const _EmergencyReserveCard(),
          _ProjectsCard(portfolio: portfolio),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.gridGap,
          children: [
            if (isWide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.gridGap,
                  children: [for (final card in cards) Expanded(child: card)],
                ),
              )
            else
              ...cards,
            _IndependenceCard(portfolio: portfolio),
          ],
        );
      },
    );
  }
}

class _EmergencyReserveCard extends ConsumerWidget {
  const _EmergencyReserveCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final progress = ref.watch(emergencyReserveProgressProvider).value;
    final months = ref.watch(emergencyMonthsProvider).value;
    return _GoalCard(
      icon: LucideIcons.piggyBank,
      title: 'Reserva de emergência',
      headline: progress == null || !progress.hasTarget
          ? '—'
          : Formatters.money(progress.target),
      children: [
        if (progress != null) ...[
          GoalBar(
            label: 'Liquidez diária',
            progress: progress,
            color: colors.forest3,
          ),
          _Line(
            label: months == null ? 'Meta' : 'Meta ($months meses)',
            value: progress.hasTarget
                ? Formatters.money(progress.target)
                : 'Sem custos essenciais no plano',
          ),
          _Line(
            label: 'Valor alocado',
            value: Formatters.money(progress.current),
          ),
        ],
        const _MonthlyShareLine(goal: InvestmentGoal.emergencyReserve),
      ],
    );
  }
}

class _ProjectsCard extends ConsumerWidget {
  const _ProjectsCard({required this.portfolio});

  final InvestmentPortfolio portfolio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    // Se os projetos não carregarem, os prazos aparecem só com o alocado.
    final summaries = ref.watch(goalProjectSummariesProvider).value ?? const [];
    ProjectHorizonSummary? summaryOf(ProjectHorizon horizon) =>
        summaries.where((summary) => summary.horizon == horizon).firstOrNull;
    final bars = [
      for (final (goal, horizon) in _goalsByHorizon)
        GoalBar(
          label: horizon.label,
          hint: horizon.description,
          progress: GoalProgress(
            current: portfolio.allocatedTo(goal),
            target: summaryOf(horizon)?.target ?? Money.zero,
          ),
          color: colors.forest3,
        ),
    ];
    final hasHorizonWithoutProjects = !_goalsByHorizon.every(
      (entry) => (summaryOf(entry.$2)?.projectCount ?? 0) > 0,
    );
    final total = Money.sum([
      for (final (goal, _) in _goalsByHorizon) portfolio.allocatedTo(goal),
    ]);
    return _GoalCard(
      icon: LucideIcons.star,
      title: 'Projetos de vida',
      headline: '${Formatters.money(total)} alocado',
      children: [
        ...bars,
        for (final (goal, horizon) in _goalsByHorizon)
          _MonthlyShareLine(
            goal: goal,
            label: 'Meta mensal · ${horizon.label.toLowerCase()}',
          ),
        if (hasHorizonWithoutProjects) const _ProjectsHint(),
      ],
    );
  }

  /// O objetivo da carteira e o prazo dos projetos que dão a meta dele.
  static const _goalsByHorizon = [
    (InvestmentGoal.shortTermProjects, ProjectHorizon.shortTerm),
    (InvestmentGoal.mediumTermProjects, ProjectHorizon.mediumTerm),
    (InvestmentGoal.longTermProjects, ProjectHorizon.longTerm),
  ];
}

/// Explica de onde vem a meta e leva à tela Futuro, onde os projetos são
/// cadastrados.
class _ProjectsHint extends StatelessWidget {
  const _ProjectsHint();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        const _Note(
          'Prazo sem meta? Cadastre projetos ativos na tela Futuro para '
          'dar uma meta a ele.',
        ),
        LinkButton(
          label: 'Ver projetos',
          onPressed: () => GoRouter.of(context).go(Destination.futuro.path),
        ),
      ],
    );
  }
}

class _IndependenceCard extends StatelessWidget {
  const _IndependenceCard({required this.portfolio});

  final InvestmentPortfolio portfolio;

  @override
  Widget build(BuildContext context) {
    final allocated = portfolio.allocatedTo(
      InvestmentGoal.financialIndependence,
    );
    return _GoalCard(
      icon: LucideIcons.umbrella,
      title: 'Independência financeira',
      headline: '${Formatters.money(allocated)} alocado',
      children: const [
        _MonthlyShareLine(goal: InvestmentGoal.financialIndependence),
        _Note(
          'O capital necessário virá do simulador de aposentadoria, na tela '
          'Futuro, que ainda não está disponível.',
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.icon,
    required this.title,
    required this.headline,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String headline;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: colors.forest2),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.cardTitle().copyWith(
                        color: colors.ink,
                      ),
                    ),
                    Text(
                      headline,
                      style: AppTypography.figure(
                        size: 20,
                      ).copyWith(color: colors.forest3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 12,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.number(
              size: 13,
              weight: FontWeight.w700,
            ).copyWith(color: colors.ink),
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.small().copyWith(color: context.colors.muted),
  );
}

/// "Meta mensal: R$ X" de um objetivo, quando a família já distribuiu a meta
/// de investimento mensal (INV-07). Sem parte para o objetivo, não aparece.
class _MonthlyShareLine extends ConsumerWidget {
  const _MonthlyShareLine({required this.goal, this.label = 'Meta mensal'});

  final InvestmentGoal goal;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(monthlyGoalSplitProvider).value?.shareOf(goal);
    if (share == null || !share.isPositive) return const SizedBox.shrink();
    return _Line(label: label, value: '${Formatters.money(share)}/mês');
  }
}
