import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';

/// A chave do alto de cada coluna (FUT-14): liga ou desliga de uma vez todos
/// os projetos da prioridade. Fica ligada enquanto algum projeto estiver
/// ativo; desligá-la desativa todos, e ligá-la ativa todos.
class PriorityActiveSwitch extends ConsumerWidget {
  const PriorityActiveSwitch({super.key, required this.column});

  final ProjectPriorityColumn column;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasActiveProject = column.activeCount > 0;
    final priorityName = column.priority.label.toLowerCase();
    return Tooltip(
      message: hasActiveProject
          ? 'Desativar todos os projetos de prioridade $priorityName'
          : 'Ativar todos os projetos de prioridade $priorityName',
      child: Switch(
        value: hasActiveProject,
        onChanged: (isActive) => _setAllActive(context, ref, isActive),
      ),
    );
  }

  Future<void> _setAllActive(
    BuildContext context,
    WidgetRef ref,
    bool isActive,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(projectRepositoryProvider)
          .setPriorityActive(column.priority, isActive: isActive);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível atualizar os projetos. Tente de novo.',
            ),
          ),
        );
    }
  }
}
