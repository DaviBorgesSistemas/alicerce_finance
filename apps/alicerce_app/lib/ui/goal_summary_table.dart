import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'format/formatters.dart';
import 'hex_color.dart';
import 'scroll_if_narrow.dart';

/// Meta × gasto × restante por classificação, com as categorias de cada uma
/// ao expandir (LAN-22, PLA-16). Quanto resta é meta menos gasto; passou da
/// meta, o valor fica negativo, com ícone e o texto "passou".
class GoalSummaryTable extends StatefulWidget {
  const GoalSummaryTable({
    super.key,
    required this.summaries,
    this.categoriesInitiallyVisible = true,
  });

  final List<GroupGoalSummary> summaries;

  /// As categorias começam abertas (Plano) ou fechadas (Lançamentos).
  final bool categoriesInitiallyVisible;

  @override
  State<GoalSummaryTable> createState() => _GoalSummaryTableState();
}

class _GoalSummaryTableState extends State<GoalSummaryTable> {
  /// As classificações que a pessoa abriu ou fechou, ao contrário do padrão.
  final _toggledGroupIds = <String>{};

  bool _isOpen(String groupId) =>
      widget.categoriesInitiallyVisible != _toggledGroupIds.contains(groupId);

  void _toggle(String groupId) => setState(() {
    if (!_toggledGroupIds.remove(groupId)) _toggledGroupIds.add(groupId);
  });

  @override
  Widget build(BuildContext context) {
    return ScrollIfNarrow(
      minWidth: _minTableWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _HeaderRow(),
          for (final summary in widget.summaries) ...[
            _GroupRow(
              summary: summary,
              isOpen: _isOpen(summary.group.id),
              onToggle: () => _toggle(summary.group.id),
            ),
            if (_isOpen(summary.group.id))
              for (final category in summary.categories)
                _CategoryRow(goal: category),
          ],
        ],
      ),
    );
  }
}

const _amountColumnWidth = 116.0;

/// Nome da classificação (~200) mais as três colunas de valores.
const _minTableWidth = 548.0;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.small(
      weight: FontWeight.w700,
    ).copyWith(color: context.colors.muted);
    Widget amount(String text) => SizedBox(
      width: _amountColumnWidth,
      child: Text(text, textAlign: TextAlign.right, style: style),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text('Classificação', style: style)),
          amount('Meta'),
          amount('Gasto'),
          amount('Restante'),
        ],
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.summary,
    required this.isOpen,
    required this.onToggle,
  });

  final GroupGoalSummary summary;
  final bool isOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                expanded: isOpen,
                label:
                    '${summary.group.name}, '
                    '${isOpen ? 'recolher' : 'mostrar'} categorias',
                excludeSemantics: true,
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(
                      isOpen
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 16,
                      color: colors.muted,
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colorFromHex(summary.group.colorHex),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        summary.group.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ..._amounts(
              context,
              goal: summary.goal,
              spent: summary.spent,
              balance: summary.balance,
              status: summary.status,
              weight: FontWeight.w700,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.goal});

  final CategoryGoal goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.only(left: 42),
      child: Row(
        children: [
          Expanded(
            child: Text(
              goal.category.name,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.small().copyWith(color: context.colors.ink2),
            ),
          ),
          ..._amounts(
            context,
            goal: goal.goal,
            spent: goal.spent,
            balance: goal.goal - goal.spent,
            status: goal.status,
            weight: FontWeight.w500,
          ),
        ],
      ),
    );
  }
}

/// As três colunas de valores. Sem meta, meta e restante viram "—".
List<Widget> _amounts(
  BuildContext context, {
  required Money goal,
  required Money spent,
  required Money balance,
  required GoalStatus status,
  required FontWeight weight,
}) {
  final colors = context.colors;
  final style = AppTypography.number(
    size: 13,
    weight: weight,
  ).copyWith(color: colors.ink);
  // Valores grandes (ou fonte aumentada) encolhem em vez de estourar a linha.
  Widget cell(Widget child) => SizedBox(
    width: _amountColumnWidth,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: child,
    ),
  );
  final hasGoal = status != GoalStatus.noGoal;
  final isOver = status == GoalStatus.overGoal;
  return [
    cell(Text(hasGoal ? Formatters.money(goal) : '—', style: style)),
    cell(Text(Formatters.money(spent), style: style)),
    cell(
      !hasGoal
          ? Text('—', style: style)
          : Semantics(
              label: isOver
                  ? 'Passou da meta em ${Formatters.money(-balance)}'
                  : 'Restam ${Formatters.money(balance)}',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  if (isOver)
                    Icon(
                      LucideIcons.circleAlert,
                      size: 13,
                      color: colors.negative,
                    ),
                  Text(
                    Formatters.money(balance),
                    style: style.copyWith(
                      color: isOver ? colors.negative : colors.positive,
                    ),
                  ),
                ],
              ),
            ),
    ),
  ];
}
