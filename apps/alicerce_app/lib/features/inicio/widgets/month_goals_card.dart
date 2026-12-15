import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/goal_progress_bar.dart';
import '../../../ui/link_button.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../../plano/plano_providers.dart';
import '../inicio_actions.dart';
import '../inicio_providers.dart';

/// "Metas do mês": as cinco metas de gasto mais perto de estourar, com o
/// gasto sobre a meta. Sem meta com gasto, leva ao Plano.
class MonthGoalsCard extends ConsumerWidget {
  const MonthGoalsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(homeGoalsProvider);
    final actions = InicioActions(context, ref);
    return AppCard(
      title: 'Metas do mês',
      trailing: LinkButton(
        label: 'Plano',
        onPressed: () => actions.goTo(Destination.plano),
      ),
      child: switch (goals) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar as metas.',
          onRetry: () => ref
            ..invalidate(budgetHistoryProvider)
            ..invalidate(categoriesProvider),
        ),
        AsyncData(:final value) when value.isEmpty => Text(
          'Defina metas no Plano para acompanhar os gastos aqui.',
          style: AppTypography.body().copyWith(color: context.colors.muted),
        ),
        AsyncData(:final value) => Column(
          children: [
            for (final (index, goal) in value.indexed)
              _MiniGoal(goal: goal, showsDivider: index > 0),
          ],
        ),
        _ => const SkeletonLines(count: 5, lineHeight: 40),
      },
    );
  }
}

class _MiniGoal extends StatelessWidget {
  const _MiniGoal({required this.goal, required this.showsDivider});

  final CategoryGoal goal;
  final bool showsDivider;

  /// A partir de 85% da meta, a barra fica âmbar (perto de estourar).
  static const _nearLimitPercent = 85;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOver = goal.status == GoalStatus.overGoal;
    final isNearLimit =
        goal.spent.cents * 100 >= goal.goal.cents * _nearLimitPercent;
    final barColor = isNearLimit ? colors.amber : colors.positive;
    final amounts =
        '${Formatters.moneyRounded(goal.spent)} / '
        '${Formatters.moneyRounded(goal.goal)}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showsDivider
            ? Border(top: BorderSide(color: colors.line2))
            : null,
      ),
      child: Column(
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              CategoryBubble(
                category: categoryOptionOf(goal.category),
                size: 26,
              ),
              Expanded(
                child: Text(
                  goal.category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(weight: FontWeight.w600),
                ),
              ),
              if (isOver)
                Icon(
                  LucideIcons.circleAlert,
                  size: 14,
                  color: colors.negative,
                  semanticLabel: 'Passou da meta',
                ),
              Text(
                amounts,
                style: AppTypography.number(
                  size: 12,
                ).copyWith(color: isOver ? colors.negative : colors.muted),
              ),
            ],
          ),
          GoalProgressBar(
            spent: goal.spent,
            goal: goal.goal,
            scaleMax: goal.spent > goal.goal ? goal.spent : goal.goal,
            color: barColor,
          ),
        ],
      ),
    );
  }
}
