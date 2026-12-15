import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../agenda/agenda_providers.dart';
import '../futuro_controller.dart';
import '../futuro_providers.dart';
import 'horizon_summary_cards.dart';
import 'priority_board.dart';
import 'project_form.dart';
import 'projects_table.dart';

/// O corpo da seção Projetos: carregando, erro, vazio ou a visão escolhida.
class ProjectsContent extends ConsumerWidget {
  const ProjectsContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final view = ref.watch(projectsViewProvider);
    final today = ref.watch(todayProvider);

    void edit(Project project) => showProjectForm(context, existing: project);

    return switch (projects) {
      AsyncError() => AppCard(
        child: LoadError(
          message: 'Não foi possível carregar os projetos.',
          onRetry: () => ref.invalidate(projectsProvider),
        ),
      ),
      AsyncData(:final value) when value.isEmpty => AppCard(
        child: EmptyState(
          icon: LucideIcons.star,
          message: 'Nenhum projeto cadastrado ainda.',
          action: FilledButton.icon(
            onPressed: () => showProjectForm(context),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Novo projeto'),
          ),
        ),
      ),
      AsyncData(:final value) => switch (view) {
        ProjectsView.priority => PriorityBoard(
          columns: groupProjectsByPriority(value),
          today: today,
          onEdit: edit,
        ),
        ProjectsView.table => ProjectsTable(
          projects: value,
          today: today,
          onEdit: edit,
        ),
        ProjectsView.summary => HorizonSummaryCards(
          summaries: summarizeProjectsByHorizon(value, today),
        ),
      },
      _ => const AppCard(child: SkeletonLines()),
    };
  }
}
