import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/category_picker.dart';
import '../rule_labels.dart';

/// Uma regra na lista: "contém  ifood  →  Restaurantes". Tocar abre a
/// edição; a lixeira exclui (com "Desfazer").
class RuleRow extends StatelessWidget {
  const RuleRow({
    super.key,
    required this.rule,
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  final CategorizationRule rule;

  /// A categoria de destino; `null` se ela não existe mais.
  final CategoryOption? category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 96,
              child: Text(
                matchTypeLabel(rule.matchType),
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                rule.pattern,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(weight: FontWeight.w600),
              ),
            ),
            Icon(LucideIcons.arrowRight, size: 16, color: colors.muted),
            Expanded(flex: 4, child: _Destination(category: category)),
            IconButton(
              tooltip: 'Excluir a regra "${rule.pattern}"',
              icon: const Icon(LucideIcons.trash2, size: 18),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({required this.category});

  final CategoryOption? category;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = this.category;
    return Row(
      spacing: 10,
      children: [
        CategoryBubble(category: category, size: 28),
        Expanded(
          child: Text(
            category?.name ?? 'Categoria removida',
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body().copyWith(
              color: category == null ? colors.muted : colors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
