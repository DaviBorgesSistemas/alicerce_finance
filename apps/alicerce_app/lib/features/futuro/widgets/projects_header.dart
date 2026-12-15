import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../futuro_controller.dart';
import 'project_form.dart';

/// Título da seção Projetos, a escolha da visão e o botão "Novo projeto".
/// Em janelas estreitas os controles descem para a linha de baixo.
class ProjectsHeader extends ConsumerWidget {
  const ProjectsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final view = ref.watch(projectsViewProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Projetos',
              style: AppTypography.sectionTitle().copyWith(color: colors.ink),
            ),
          ),
          Text(
            'Visualizar:',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
          SegmentedButton<ProjectsView>(
            segments: [
              for (final option in ProjectsView.values)
                ButtonSegment(value: option, label: Text(option.label)),
            ],
            selected: {view},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                ref.read(projectsViewProvider.notifier).show(selection.single),
          ),
          OutlinedButton.icon(
            onPressed: () => showProjectForm(context),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Novo projeto'),
          ),
        ],
      ),
    );
  }
}
