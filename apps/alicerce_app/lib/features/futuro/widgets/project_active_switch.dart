import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';

/// A chave que liga e desliga o projeto (FUT-13): projeto desligado não
/// entra nos totais, no resumo nem na Agenda.
class ProjectActiveSwitch extends ConsumerWidget {
  const ProjectActiveSwitch({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Tooltip(
      message: project.isActive
          ? 'Desativar ${project.name}'
          : 'Ativar ${project.name}',
      child: Switch(
        value: project.isActive,
        onChanged: (isActive) => _setActive(context, ref, isActive),
      ),
    );
  }

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    bool isActive,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(projectRepositoryProvider)
          .setActive(project.id, isActive: isActive);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível atualizar o projeto. Tente de novo.',
            ),
          ),
        );
    }
  }
}
