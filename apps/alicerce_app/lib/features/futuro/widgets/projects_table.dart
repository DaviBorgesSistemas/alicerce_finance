import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import 'project_active_switch.dart';
import 'project_type_bubble.dart';

/// A visão Tabela (FUT-11): um projeto por linha, números à direita. Abaixo
/// da largura mínima a tabela rola na horizontal.
class ProjectsTable extends StatelessWidget {
  const ProjectsTable({
    super.key,
    required this.projects,
    required this.today,
    required this.onEdit,
  });

  final List<Project> projects;
  final DateTime today;
  final ValueChanged<Project> onEdit;

  static const _minWidth = 900.0;

  @override
  Widget build(BuildContext context) {
    final byDate = [...projects]
      ..sort((a, b) => a.targetDate.compareTo(b.targetDate));
    return AppCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: constraints.maxWidth < _minWidth
                ? _minWidth
                : constraints.maxWidth,
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                horizontalInside: BorderSide(color: context.colors.line),
              ),
              columnWidths: const {
                0: FixedColumnWidth(56),
                1: FlexColumnWidth(3),
                2: FixedColumnWidth(110),
                3: FixedColumnWidth(110),
                4: FixedColumnWidth(130),
                5: FixedColumnWidth(130),
                6: FixedColumnWidth(130),
                7: FixedColumnWidth(80),
              },
              children: [
                const _HeaderRow(),
                for (final project in byDate) _projectRow(context, project),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TableRow _projectRow(BuildContext context, Project project) {
    final colors = context.colors;
    final monthlySaving = project.monthlySavingNeeded(today);
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 0, 8),
          child: ProjectTypeBubble(categoryId: project.categoryId, size: 28),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => onEdit(project),
            style: TextButton.styleFrom(
              foregroundColor: colors.ink,
              minimumSize: const Size(0, AppSizes.minimumTapTarget),
              alignment: Alignment.centerLeft,
            ),
            child: Text(
              project.isActive ? project.name : '${project.name} (inativo)',
              style: AppTypography.body(weight: FontWeight.w600),
            ),
          ),
        ),
        _TextCell(project.priority.label),
        _TextCell(Formatters.date(project.targetDate), isNumber: true),
        _MoneyCell(project.target),
        _MoneyCell(project.allocated),
        monthlySaving.isPositive
            ? _MoneyCell(monthlySaving)
            : const _TextCell('—', isRightAligned: true),
        Align(
          alignment: Alignment.centerLeft,
          child: ProjectActiveSwitch(project: project),
        ),
      ],
    );
  }
}

class _HeaderRow extends TableRow {
  const _HeaderRow()
    : super(
        children: const [
          _HeaderCell(''),
          _HeaderCell('Projeto'),
          _HeaderCell('Prioridade'),
          _HeaderCell('Data'),
          _HeaderCell('Meta', isRightAligned: true),
          _HeaderCell('Alocado', isRightAligned: true),
          _HeaderCell('Falta / mês', isRightAligned: true),
          _HeaderCell('Ativo'),
        ],
      );
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.label, {this.isRightAligned = false});

  final String label;
  final bool isRightAligned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Text(
        label,
        textAlign: isRightAligned ? TextAlign.right : TextAlign.left,
        style: AppTypography.small(
          weight: FontWeight.w700,
        ).copyWith(color: context.colors.muted),
      ),
    );
  }
}

class _TextCell extends StatelessWidget {
  const _TextCell(
    this.text, {
    this.isNumber = false,
    this.isRightAligned = false,
  });

  final String text;
  final bool isNumber;
  final bool isRightAligned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(
        text,
        textAlign: isRightAligned ? TextAlign.right : TextAlign.left,
        style: isNumber ? AppTypography.number(size: 13) : AppTypography.body(),
      ),
    );
  }
}

class _MoneyCell extends StatelessWidget {
  const _MoneyCell(this.value);

  final Money value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Align(
        alignment: Alignment.centerRight,
        child: MoneyText(value, size: 13),
      ),
    );
  }
}
