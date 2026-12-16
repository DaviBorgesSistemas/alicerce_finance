import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/notice_banner.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../goals_import_actions.dart';
import '../plano_controller.dart';
import '../plano_providers.dart';
import 'category_budget_form.dart';
import 'goal_savings_callout.dart';
import 'goal_row.dart';
import 'goals_toolbar.dart';

/// Metas por categoria no mês ou no ano (PLA-09 a PLA-13): gasto, meta e
/// quanto resta em cada categoria de gasto e de investimento. No alto, a
/// economia ao cumprir as metas do plano de hoje (PLA-08).
class GoalsCard extends ConsumerWidget {
  const GoalsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(planoControllerProvider);
    final controller = ref.read(planoControllerProvider.notifier);
    final goals = ref.watch(categoryGoalsProvider);
    final summary = ref.watch(
      currentPlanProvider.select((plan) => plan.value?.summary),
    );
    final onAdd = view.isReadOnly ? null : () => _addGoal(context, ref);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (summary != null) GoalSavingsCallout(summary: summary),
          GoalsToolbar(
            view: view,
            onPrevious: controller.showPrevious,
            onNext: controller.showNext,
            onPeriodChanged: controller.showPeriod,
            onNextSort: controller.showNextSort,
            onAdd: onAdd,
            onImport: view.isReadOnly
                ? null
                : () => GoalsImportActions(ref).importFromSpreadsheet(context),
          ),
          if (view.isReadOnly)
            const NoticeBanner(
              icon: LucideIcons.lock,
              message:
                  'Mês passado: só para consulta. Mudanças no plano valem '
                  'a partir do mês atual.',
            ),
          switch (goals) {
            AsyncError() => LoadError(
              message: 'Não foi possível carregar as metas.',
              onRetry: () => ref
                ..invalidate(budgetHistoryProvider)
                ..invalidate(spendingProvider)
                ..invalidate(categoriesProvider),
            ),
            AsyncData(value: final goals) when goals.isEmpty => EmptyState(
              icon: LucideIcons.target,
              message:
                  'Nenhuma meta neste período. Defina quanto vocês querem '
                  'gastar em cada categoria e acompanhe aqui.',
              action: onAdd == null
                  ? null
                  : FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(LucideIcons.circlePlus, size: 16),
                      label: const Text('Adicionar meta'),
                    ),
            ),
            AsyncData(value: final goals) => _GoalList(
              goals: goals,
              periodLabel: view.period == PlanPeriod.annual ? 'Ano' : 'Mês',
              onEdit: view.isReadOnly
                  ? null
                  : (goal) => _editGoal(context, ref, goal.category),
            ),
            _ => const SkeletonLines(count: 5, lineHeight: 72),
          },
        ],
      ),
    );
  }

  /// "Adicionar meta": escolhe a categoria e abre média e meta dela.
  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    final plan = ref.read(currentPlanProvider).value;
    if (plan == null) return;
    final options = [
      for (final category in plan.categories)
        if (!category.isArchived && _acceptsGoal(category.group))
          categoryOptionOf(category),
    ];
    final chosen = await showCategoryPicker(
      context,
      options: options,
      title: 'Adicionar meta',
    );
    if (chosen == null || !context.mounted) return;
    final category = plan.categories.firstWhere((c) => c.id == chosen.id);
    await _editGoal(context, ref, category);
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final plan = ref.read(currentPlanProvider).value;
    if (plan == null) return;
    await showCategoryBudgetForm(
      context,
      category: category,
      current: plan.valuesOf(category.id),
    );
  }

  static bool _acceptsGoal(CategoryGroup group) =>
      group.kind == CategoryGroupKind.expense ||
      group.kind == CategoryGroupKind.investment;
}

class _GoalList extends StatelessWidget {
  const _GoalList({
    required this.goals,
    required this.periodLabel,
    required this.onEdit,
  });

  final List<CategoryGoal> goals;
  final String periodLabel;
  final void Function(CategoryGoal goal)? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onEdit = this.onEdit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, goal) in goals.indexed) ...[
          if (index > 0) Divider(height: 1, color: colors.line2),
          GoalRow(
            goal: goal,
            periodLabel: periodLabel,
            onEdit: onEdit == null ? null : () => onEdit(goal),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Gasto pela data do lançamento; compras no cartão contam no dia '
            'da compra.',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        ),
      ],
    );
  }
}
