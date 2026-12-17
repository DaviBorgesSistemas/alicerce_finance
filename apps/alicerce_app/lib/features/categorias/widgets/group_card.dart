import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/hex_color.dart';
import '../category_catalog.dart';
import '../category_catalog_messages.dart';
import 'category_row.dart';
import '../../../ui/title_with_actions.dart';

enum _GroupAction { moveUp, moveDown, delete }

/// O cartão de uma classificação: nome, tipo, cor e as categorias dela.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.catalog,
    required this.isFirst,
    required this.isLast,
    required this.onEditGroup,
    required this.onMoveGroup,
    required this.onDeleteGroup,
    required this.onAddCategory,
    required this.onEditCategory,
    required this.onMoveCategory,
    required this.onSetCategoryArchived,
  });

  final CategoryGroup group;
  final CategoryCatalog catalog;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEditGroup;
  final ValueChanged<MoveDirection> onMoveGroup;
  final VoidCallback onDeleteGroup;
  final VoidCallback onAddCategory;
  final ValueChanged<Category> onEditCategory;
  final void Function(Category category, MoveDirection direction)
  onMoveCategory;
  final void Function(Category category, {required bool isArchived})
  onSetCategoryArchived;

  @override
  Widget build(BuildContext context) {
    final categories = catalog.categoriesOf(group);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          _Header(
            group: group,
            canDelete: !group.isDefault && categories.isEmpty,
            isFirst: isFirst,
            isLast: isLast,
            onEdit: onEditGroup,
            onMove: onMoveGroup,
            onDelete: onDeleteGroup,
            onAddCategory: onAddCategory,
          ),
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nenhuma categoria nesta classificação.',
                style: AppTypography.small().copyWith(
                  color: context.colors.muted,
                ),
              ),
            ),
          for (final (index, category) in categories.indexed)
            CategoryRow(
              key: ValueKey(category.id),
              category: category,
              transactionCount: catalog.usage.transactionsOfCategory(
                category.id,
              ),
              subcategoryCount: [
                for (final sub in catalog.subcategoriesOf(category.id))
                  if (!sub.isArchived) sub,
              ].length,
              canMoveUp: index > 0,
              canMoveDown: index < categories.length - 1,
              onEdit: () => onEditCategory(category),
              onMove: (direction) => onMoveCategory(category, direction),
              onSetArchived: (isArchived) =>
                  onSetCategoryArchived(category, isArchived: isArchived),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.group,
    required this.canDelete,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onMove,
    required this.onDelete,
    required this.onAddCategory,
  });

  final CategoryGroup group;
  final bool canDelete;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final ValueChanged<MoveDirection> onMove;
  final VoidCallback onDelete;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = colorFromHex(group.colorHex);
    return TitleWithActions(
      spacing: 4,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(LucideIcons.tags, size: 17, color: color),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    group.name,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle().copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                Text(
                  groupKindLabel(group.kind),
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Editar ${group.name}',
          icon: const Icon(LucideIcons.pencil, size: 18),
          onPressed: onEdit,
        ),
        PopupMenuButton<_GroupAction>(
          tooltip: 'Mais ações de ${group.name}',
          icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
          constraints: const BoxConstraints(minWidth: 180),
          onSelected: (action) => switch (action) {
            _GroupAction.moveUp => onMove(MoveDirection.up),
            _GroupAction.moveDown => onMove(MoveDirection.down),
            _GroupAction.delete => onDelete(),
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _GroupAction.moveUp,
              enabled: !isFirst,
              child: const Text('Subir'),
            ),
            PopupMenuItem(
              value: _GroupAction.moveDown,
              enabled: !isLast,
              child: const Text('Descer'),
            ),
            if (!group.isDefault)
              PopupMenuItem(
                value: _GroupAction.delete,
                enabled: canDelete,
                child: Text(
                  canDelete ? 'Excluir' : 'Excluir (só sem categorias)',
                ),
              ),
          ],
        ),
        if (group.acceptsFamilyCategories)
          OutlinedButton.icon(
            onPressed: onAddCategory,
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Categoria'),
          ),
      ],
    );
  }
}
