import 'dart:math';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/progress_bar.dart';
import '../project_deadline_label.dart';
import 'project_active_switch.dart';
import 'project_type_bubble.dart';

/// Um projeto na visão Prioridade (`.project` do protótipo): tipo, chave de
/// ativo, data e prazo, nome (abre a edição) e barra do que já foi alocado.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.today,
    required this.onEdit,
  });

  final Project project;
  final DateTime today;
  final VoidCallback onEdit;

  /// Acima disto o percentual vira "999%": evita número gigante quando a
  /// meta é muito pequena perto do que foi alocado.
  static const _maxDisplayedRatio = 9.99;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = AppTypography.small().copyWith(color: colors.muted);
    final dateLine = [
      if (!project.isActive) 'Inativo',
      Formatters.date(project.targetDate),
      projectDeadlineLabel(project, today),
    ].join(' · ');
    final allocatedLine = project.target.isPositive
        ? 'Alocado: ${Formatters.money(project.allocated)} '
              '(${Formatters.percent(min(project.allocatedRatio, _maxDisplayedRatio))})'
        : 'Alocado: ${Formatters.money(project.allocated)}';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 9,
          children: [
            Row(
              children: [
                ProjectTypeBubble(categoryId: project.categoryId),
                const Spacer(),
                ProjectActiveSwitch(project: project),
              ],
            ),
            // Projeto inativo fica esmaecido, mas o texto "Inativo" na data
            // garante que a cor não é a única pista.
            Opacity(
              opacity: project.isActive ? 1 : 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 9,
                children: [
                  Text(
                    dateLine,
                    style: small.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: onEdit,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        minimumSize: const Size(0, AppSizes.minimumTapTarget),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Text(
                        project.name,
                        style: AppTypography.body(weight: FontWeight.w700),
                      ),
                    ),
                  ),
                  ProgressBar(
                    ratio: project.allocatedRatio,
                    color: colors.positive,
                  ),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Text(allocatedLine, style: small),
                      Text(
                        'Meta: ${Formatters.money(project.target)}',
                        style: small,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
