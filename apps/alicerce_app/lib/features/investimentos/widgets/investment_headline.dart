import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/link_button.dart';
import '../../../ui/money_text.dart';
import '../../../ui/progress_bar.dart';
import '../investimentos_providers.dart';
import 'goal_split_form.dart';
import 'monthly_goal_form.dart';

/// O alto da tela: total investido, meta de investimento mensal e quanto
/// já foi investido no mês (INV-01, INV-02).
class InvestmentHeadline extends ConsumerWidget {
  const InvestmentHeadline({super.key});

  static const _sideBySideMinWidth = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(portfolioProvider).value?.total;
    final goal = ref.watch(monthlyInvestmentGoalProvider).value;
    final split = ref.watch(monthlyGoalSplitProvider).value;
    final tiles = [
      KpiTile(
        label: 'Investimentos totais',
        icon: LucideIcons.chartColumn,
        value: total == null ? const Text('—') : MoneyText(total, size: 25),
      ),
      KpiTile(
        label: 'Meta de investimento mensal',
        icon: LucideIcons.target,
        value: goal == null || goal.isZero
            ? const Text('Sem meta')
            : MoneyText(goal, size: 25),
        caption: goal == null
            ? null
            : Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LinkButton(
                    label: goal.isZero ? 'Definir meta' : 'Alterar meta',
                    onPressed: () =>
                        showMonthlyGoalForm(context, current: goal),
                  ),
                  if (split != null && !goal.isZero)
                    LinkButton(
                      label: 'Distribuir meta',
                      onPressed: () =>
                          showGoalSplitForm(context, current: split),
                    ),
                  if (split != null && split.isOverAssigned)
                    Text(
                      'A divisão passa da meta em '
                      '${Formatters.money(-split.unassigned)}.',
                      style: AppTypography.small().copyWith(
                        color: context.colors.negative,
                      ),
                    ),
                ],
              ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSideBySide = constraints.maxWidth >= _sideBySideMinWidth;
        final progress = _MonthProgressCard(goal: goal ?? Money.zero);
        if (!isSideBySide) {
          return Column(
            spacing: AppSizes.gridGap,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.gridGap,
                  children: [for (final tile in tiles) Expanded(child: tile)],
                ),
              ),
              progress,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.gridGap,
            children: [
              for (final tile in tiles) Expanded(flex: 2, child: tile),
              Expanded(flex: 3, child: progress),
            ],
          ),
        );
      },
    );
  }
}

/// "Investido em dezembro: R$ 800,00 de R$ 1.500,00" com a barra; sem meta,
/// convida a criar uma.
class _MonthProgressCard extends ConsumerWidget {
  const _MonthProgressCard({required this.goal});

  final Money goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final progress = ref.watch(monthlyInvestmentProgressProvider).value;
    final monthName = Formatters.monthName(
      Month.of(ref.watch(clockProvider)()),
    );
    final body = AppTypography.body().copyWith(color: colors.ink2);

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (progress == null)
            Text('Calculando o mês…', style: body)
          else if (!progress.hasTarget) ...[
            Text(
              'Vocês ainda não têm uma meta de investimento mensal. '
              'Já investiram ${Formatters.money(progress.current)} em '
              '$monthName.',
              style: body,
            ),
            LinkButton(
              label: 'Criar meta',
              onPressed: () => showMonthlyGoalForm(context, current: goal),
            ),
          ] else ...[
            Text.rich(
              TextSpan(
                style: body,
                children: [
                  TextSpan(text: 'Investido em $monthName: '),
                  TextSpan(
                    text: Formatters.money(progress.current),
                    style: AppTypography.body(
                      weight: FontWeight.w700,
                    ).copyWith(color: colors.ink),
                  ),
                  TextSpan(text: ' de ${Formatters.money(progress.target)}'),
                  TextSpan(
                    text: progress.isReached ? ' · meta cumprida' : '',
                    style: AppTypography.body(
                      weight: FontWeight.w700,
                    ).copyWith(color: colors.positive),
                  ),
                ],
              ),
            ),
            ProgressBar(ratio: progress.ratio!, color: colors.positive),
            Text(
              'Conta os lançamentos das categorias de investimento.',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
