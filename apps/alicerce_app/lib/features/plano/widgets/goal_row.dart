import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/goal_progress_bar.dart';
import '../../../ui/hex_color.dart';
import '../../categorias/categories_provider.dart';

/// Uma meta do período (`.plan-item` do protótipo): nome, média (riscada se
/// a meta for menor, PLA-11), barra do gasto com marcador na meta e quanto
/// resta (PLA-10).
///
/// [onEdit] `null` = mês passado, só para leitura.
class GoalRow extends StatelessWidget {
  const GoalRow({
    super.key,
    required this.goal,
    required this.periodLabel,
    required this.onEdit,
  });

  final CategoryGoal goal;

  /// "Mês" ou "Ano".
  final String periodLabel;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOver = goal.status == GoalStatus.overGoal;
    return MergeSemantics(
      child: Semantics(
        label: _spokenSummary(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              CategoryBubble(category: categoryOptionOf(goal.category)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: _GoalName(
                            name: goal.category.name,
                            isOver: isOver,
                            onEdit: onEdit,
                          ),
                        ),
                        _AverageChip(
                          average: goal.average,
                          isStruck: goal.isAverageStruck,
                        ),
                      ],
                    ),
                    GoalProgressBar(
                      spent: goal.spent,
                      goal: goal.goal,
                      scaleMax: _largest([goal.spent, goal.goal, goal.average]),
                      color: colorFromHex(goal.category.group.colorHex),
                    ),
                    DefaultTextStyle.merge(
                      style: AppTypography.small().copyWith(
                        color: colors.muted,
                      ),
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text(
                              '$periodLabel: ${Formatters.money(goal.spent)} '
                              '(${_situation()})',
                              style: isOver
                                  ? TextStyle(
                                      color: colors.negative,
                                      fontWeight: FontWeight.w700,
                                    )
                                  : null,
                            ),
                          ),
                          Text(
                            goal.status == GoalStatus.noGoal
                                ? 'Sem meta'
                                : 'Meta: ${Formatters.money(goal.goal)}',
                            style: TextStyle(
                              color: colors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// O texto diz o que a cor diz (estourou, resta), para quem não distingue
  /// cores.
  String _situation() => switch (goal.status) {
    GoalStatus.withinGoal => 'restam ${Formatters.money(goal.remaining)}',
    GoalStatus.overGoal => 'passou ${Formatters.money(goal.excess)}',
    GoalStatus.noGoal => 'defina uma meta',
  };

  String _spokenSummary() {
    final goalText = goal.status == GoalStatus.noGoal
        ? 'sem meta'
        : 'meta ${Formatters.money(goal.goal)}';
    return '${goal.category.name}: gasto ${Formatters.money(goal.spent)}, '
        '$goalText, ${_situation()}, média ${Formatters.money(goal.average)}';
  }

  static Money _largest(List<Money> values) =>
      values.reduce((largest, value) => value > largest ? value : largest);
}

class _GoalName extends StatelessWidget {
  const _GoalName({
    required this.name,
    required this.isOver,
    required this.onEdit,
  });

  final String name;
  final bool isOver;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isOver ? colors.negative : colors.ink;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body(
              weight: FontWeight.w700,
            ).copyWith(color: color),
          ),
        ),
        if (isOver) Icon(LucideIcons.info, size: 15, color: color),
      ],
    );
    final onEdit = this.onEdit;
    return Align(
      alignment: Alignment.centerLeft,
      child: onEdit == null
          ? label
          : Tooltip(
              message: 'Editar média e meta',
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: label,
                ),
              ),
            ),
    );
  }
}

/// "média R$ 1.500,00", riscada quando a meta é menor (economia pretendida).
class _AverageChip extends StatelessWidget {
  const _AverageChip({required this.average, required this.isStruck});

  final Money average;
  final bool isStruck;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'média '),
            TextSpan(
              text: Formatters.money(average),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: isStruck ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
        style: AppTypography.small().copyWith(
          color: colors.muted,
          fontSize: 12,
        ),
      ),
    );
  }
}
