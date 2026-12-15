import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../plano_providers.dart';
import 'group_budget_editor.dart';
import 'recalculate_averages_button.dart';

/// "Médias por classificação" (PLA-06): média e meta somadas de cada
/// classificação do plano de hoje, com "Editar" para preencher as
/// categorias dela de uma vez.
class GroupBudgetsCard extends ConsumerWidget {
  const GroupBudgetsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider);
    return AppCard(
      title: 'Médias por classificação',
      trailing: switch (plan) {
        AsyncData(:final value) => RecalculateAveragesButton(plan: value),
        _ => null,
      },
      child: switch (plan) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar o plano.',
          onRetry: () => ref
            ..invalidate(budgetHistoryProvider)
            ..invalidate(categoriesProvider),
        ),
        AsyncData(:final value) => Column(
          children: [
            for (final (index, groupBudget) in value.summary.groups.indexed)
              _GroupBudgetRow(
                groupBudget: groupBudget,
                showsDivider: index > 0,
                onEdit: () => showGroupBudgetEditor(
                  context,
                  group: groupBudget.group,
                  plan: value,
                ),
              ),
          ],
        ),
        _ => const SkeletonLines(count: 6, lineHeight: 48),
      },
    );
  }
}

class _GroupBudgetRow extends StatelessWidget {
  const _GroupBudgetRow({
    required this.groupBudget,
    required this.showsDivider,
    required this.onEdit,
  });

  final GroupBudget groupBudget;
  final bool showsDivider;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final group = groupBudget.group;
    final values = groupBudget.values;
    final groupColor = colorFromHex(group.colorHex);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showsDivider
            ? Border(top: BorderSide(color: colors.line))
            : null,
      ),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: groupColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              group.kind == CategoryGroupKind.income
                  ? LucideIcons.banknote
                  : LucideIcons.tags,
              size: 16,
              color: groupColor,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  style: AppTypography.body(weight: FontWeight.w600),
                ),
                Text(
                  'Média ${Formatters.money(values.average)} · '
                  'Meta ${Formatters.money(values.goal)}',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(LucideIcons.pencil, size: 15),
            label: Text('Editar', semanticsLabel: 'Editar ${group.name}'),
          ),
        ],
      ),
    );
  }
}
