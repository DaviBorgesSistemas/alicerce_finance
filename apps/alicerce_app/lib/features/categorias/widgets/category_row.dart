import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../categories_provider.dart';
import '../../../app/theme/screen_size.dart';

enum _CategoryAction { moveUp, moveDown, archive, unarchive }

/// Uma categoria na lista da classificação: ícone, nome, descrição, número
/// de lançamentos e o menu de ordem e arquivo. Tocar abre a edição.
class CategoryRow extends StatelessWidget {
  const CategoryRow({
    super.key,
    required this.category,
    required this.transactionCount,
    required this.subcategoryCount,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onEdit,
    required this.onMove,
    required this.onSetArchived,
  });

  final Category category;
  final int transactionCount;
  final int subcategoryCount;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onEdit;
  final ValueChanged<MoveDirection> onMove;
  final ValueChanged<bool> onSetArchived;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: 12,
          children: [
            Opacity(
              opacity: category.isArchived ? 0.5 : 1,
              child: CategoryBubble(category: categoryOptionOf(category)),
            ),
            Expanded(child: _NameAndDescription(category: category)),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.screenSize.isMobile ? 96 : 260,
              ),
              child: Text(
                _countLabel(),
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
            ),
            _Menu(
              category: category,
              canMoveUp: canMoveUp,
              canMoveDown: canMoveDown,
              onMove: onMove,
              onSetArchived: onSetArchived,
            ),
          ],
        ),
      ),
    );
  }

  String _countLabel() {
    final transactions = transactionCount == 1
        ? '1 lançamento'
        : '$transactionCount lançamentos';
    if (subcategoryCount == 0) return transactions;
    final subcategories = subcategoryCount == 1
        ? '1 subcategoria'
        : '$subcategoryCount subcategorias';
    return '$subcategories · $transactions';
  }
}

class _NameAndDescription extends StatelessWidget {
  const _NameAndDescription({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nameColor = category.isArchived ? colors.muted : colors.ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                category.name,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(
                  weight: FontWeight.w500,
                ).copyWith(color: nameColor),
              ),
            ),
            if (category.isArchived)
              Icon(LucideIcons.archive, size: 14, color: colors.muted),
            if (category.isArchived)
              Text(
                'Arquivada',
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
          ],
        ),
        if (category.description.isNotEmpty)
          Text(
            category.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.category,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMove,
    required this.onSetArchived,
  });

  final Category category;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<MoveDirection> onMove;
  final ValueChanged<bool> onSetArchived;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_CategoryAction>(
      tooltip: 'Mais ações de ${category.name}',
      icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
      constraints: const BoxConstraints(minWidth: 180),
      onSelected: (action) => switch (action) {
        _CategoryAction.moveUp => onMove(MoveDirection.up),
        _CategoryAction.moveDown => onMove(MoveDirection.down),
        _CategoryAction.archive => onSetArchived(true),
        _CategoryAction.unarchive => onSetArchived(false),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _CategoryAction.moveUp,
          enabled: canMoveUp,
          child: const Text('Subir'),
        ),
        PopupMenuItem(
          value: _CategoryAction.moveDown,
          enabled: canMoveDown,
          child: const Text('Descer'),
        ),
        if (category.isArchived)
          const PopupMenuItem(
            value: _CategoryAction.unarchive,
            child: Text('Desarquivar'),
          )
        else
          PopupMenuItem(
            value: _CategoryAction.archive,
            // O app usa estas categorias sozinho (faturas, transferências).
            enabled: !category.isManagedByApp,
            child: const Text('Arquivar'),
          ),
      ],
    );
  }
}
