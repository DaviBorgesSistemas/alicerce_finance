import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import 'priority_active_switch.dart';
import 'project_card.dart';

/// A visão Prioridade (FUT-10): três colunas, Essencial, Desejo e Sonho, no
/// formato de quadro do protótipo (`.kanban`). Em janelas estreitas o quadro
/// rola na horizontal em vez de espremer os cartões.
class PriorityBoard extends StatelessWidget {
  const PriorityBoard({
    super.key,
    required this.columns,
    required this.today,
    required this.onEdit,
  });

  final List<ProjectPriorityColumn> columns;
  final DateTime today;
  final ValueChanged<Project> onEdit;

  static const _columnMinWidth = 260.0;
  static const _columnGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final minWidth =
        columns.length * _columnMinWidth + (columns.length - 1) * _columnGap;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: constraints.maxWidth < minWidth
              ? minWidth
              : constraints.maxWidth,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _columnGap,
            children: [
              for (final column in columns)
                Expanded(
                  child: _PriorityColumn(
                    column: column,
                    today: today,
                    onEdit: onEdit,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityColumn extends StatelessWidget {
  const _PriorityColumn({
    required this.column,
    required this.today,
    required this.onEdit,
  });

  final ProjectPriorityColumn column;
  final DateTime today;
  final ValueChanged<Project> onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface3,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            _ColumnHead(column: column),
            if (column.projects.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Sem projetos',
                  textAlign: TextAlign.center,
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ),
            for (final project in column.projects)
              ProjectCard(
                project: project,
                today: today,
                onEdit: () => onEdit(project),
              ),
          ],
        ),
      ),
    );
  }
}

class _ColumnHead extends StatelessWidget {
  const _ColumnHead({required this.column});

  final ProjectPriorityColumn column;

  static const _accentHeight = 4.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = switch (column.priority) {
      ProjectPriority.essential => colors.lime,
      ProjectPriority.wish => colors.forest3,
      ProjectPriority.dream => colors.amber,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: accent,
              child: const SizedBox(height: _accentHeight),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 14),
              child: Row(
                children: [
                  Expanded(child: _ColumnTitle(column: column)),
                  if (column.projects.isNotEmpty)
                    PriorityActiveSwitch(column: column),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColumnTitle extends StatelessWidget {
  const _ColumnTitle({required this.column});

  final ProjectPriorityColumn column;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          column.priority.label.toUpperCase(),
          style: AppTypography.overline().copyWith(color: colors.muted),
        ),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MoneyText(column.activeTarget, size: 21),
            Text(
              '· ${Formatters.count(column.activeCount, 'ativo', 'ativos')}',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ],
        ),
      ],
    );
  }
}
