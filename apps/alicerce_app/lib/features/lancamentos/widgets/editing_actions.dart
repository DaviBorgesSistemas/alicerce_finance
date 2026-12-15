import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';

/// "Excluir" e "Duplicar" no rodapé do painel de edição. Fecham o painel
/// antes de agir: a exclusão oferece "Desfazer" e a cópia abre outro painel.
class EditingActions extends StatelessWidget {
  const EditingActions({
    super.key,
    required this.itemName,
    required this.enabled,
    this.onDelete,
    this.onDuplicate,
  });

  /// "lançamento", "transferência": completa as dicas dos botões.
  final String itemName;
  final bool enabled;
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;

  void _closePanelThen(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final (onDelete, onDuplicate) = (this.onDelete, this.onDuplicate);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onDelete != null)
          IconButton(
            tooltip: 'Excluir $itemName',
            color: context.colors.negative,
            icon: const Icon(LucideIcons.trash2, size: 18),
            onPressed: enabled
                ? () => _closePanelThen(context, onDelete)
                : null,
          ),
        if (onDuplicate != null)
          IconButton(
            tooltip: 'Duplicar $itemName',
            icon: const Icon(LucideIcons.copy, size: 18),
            onPressed: enabled
                ? () => _closePanelThen(context, onDuplicate)
                : null,
          ),
      ],
    );
  }
}
