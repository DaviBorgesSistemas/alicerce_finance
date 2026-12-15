import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Como a seção Projetos é desenhada (FUT-10, FUT-11 e FUT-12).
enum ProjectsView {
  priority('Prioridade'),
  table('Tabela'),
  summary('Resumo');

  const ProjectsView(this.label);

  final String label;
}

final projectsViewProvider =
    NotifierProvider<ProjectsViewController, ProjectsView>(
      ProjectsViewController.new,
    );

/// A visão escolhida; continua igual ao sair e voltar para a tela. Não grava
/// nada.
class ProjectsViewController extends Notifier<ProjectsView> {
  @override
  ProjectsView build() => ProjectsView.priority;

  void show(ProjectsView view) => state = view;
}
