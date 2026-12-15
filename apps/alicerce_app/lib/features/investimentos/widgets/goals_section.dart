import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../plano/plano_providers.dart';
import '../investimentos_providers.dart';
import 'goal_bar.dart';

/// Os três objetivos da carteira (INV-04 a INV-06): reserva de emergência,
/// projetos de vida e independência financeira, cada um com quanto está
/// alocado.
///
/// A meta dos projetos vem da tela Futuro e a da independência, do
/// simulador de aposentadoria; até lá os dois mostram só o valor alocado.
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
      ],
    );
  }
}

class _ProjectsCard extends StatelessWidget {
  const _ProjectsCard({required this.portfolio});

  final InvestmentPortfolio portfolio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    GoalProgress allocatedTo(InvestmentGoal goal) =>
        GoalProgress(current: portfolio.allocatedTo(goal), target: Money.zero);
    final total = Money.sum([
      portfolio.allocatedTo(InvestmentGoal.shortTermProjects),
      portfolio.allocatedTo(InvestmentGoal.mediumTermProjects),
      portfolio.allocatedTo(InvestmentGoal.longTermProjects),
    ]);
    return _GoalCard(
      icon: LucideIcons.star,
      title: 'Projetos de vida',
      headline: '${Formatters.money(total)} alocado',
      children: [
        GoalBar(
          label: 'Curto prazo',
          hint: '1–2 anos',
          progress: allocatedTo(InvestmentGoal.shortTermProjects),
          color: colors.forest3,
        ),
        GoalBar(
          label: 'Médio prazo',
          hint: '3–4 anos',
          progress: allocatedTo(InvestmentGoal.mediumTermProjects),
          color: colors.forest3,
        ),
        GoalBar(
          label: 'Longo prazo',
          hint: '+5 anos',
          progress: allocatedTo(InvestmentGoal.longTermProjects),
          color: colors.forest3,
        ),
        const _Note(
          'A meta de cada prazo virá dos projetos da tela Futuro, que ainda '
          'não está disponível.',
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
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        ),
        Text(
          value,
          style: AppTypography.number(
            size: 13,
            weight: FontWeight.w700,
          ).copyWith(color: colors.ink),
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
