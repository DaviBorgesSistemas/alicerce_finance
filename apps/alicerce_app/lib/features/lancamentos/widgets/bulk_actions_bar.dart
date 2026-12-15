import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';

/// Ações sobre os lançamentos selecionados: categorizar, adicionar tag e
/// excluir (com "Desfazer").
class BulkActionsBar extends StatelessWidget {
  const BulkActionsBar({
    super.key,
    required this.selectedCount,
    required this.onCategorize,
    required this.onAddTag,
    required this.onDelete,
    required this.onClearSelection,
  });

  final int selectedCount;
  final VoidCallback onCategorize;
  final VoidCallback onAddTag;
  final VoidCallback onDelete;
  final VoidCallback onClearSelection;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = selectedCount == 1
        ? '1 selecionado'
        : '$selectedCount selecionados';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      color: colors.limeSoft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                selected,
                style: AppTypography.body(weight: FontWeight.w700),
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: onCategorize,
            icon: const Icon(LucideIcons.tags, size: 16),
            label: const Text('Categorizar'),
          ),
          OutlinedButton.icon(
            onPressed: onAddTag,
            icon: const Icon(LucideIcons.tag, size: 16),
            label: const Text('Adicionar tag'),
          ),
          OutlinedButton.icon(
            onPressed: onDelete,
            style: OutlinedButton.styleFrom(foregroundColor: colors.negative),
            icon: const Icon(LucideIcons.trash2, size: 16),
            label: Text(
              'Excluir ${Formatters.count(selectedCount, 'lançamento', 'lançamentos')}',
            ),
          ),
          TextButton(
            onPressed: onClearSelection,
            child: const Text('Limpar seleção'),
          ),
        ],
      ),
    );
  }
}
