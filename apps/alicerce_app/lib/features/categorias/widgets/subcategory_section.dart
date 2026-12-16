import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../categories_provider.dart';
import '../category_catalog_actions.dart';
import '../category_catalog_messages.dart';
import 'subcategory_name_dialog.dart';

enum _SubcategoryAction { rename, moveUp, moveDown, archive, unarchive }

/// As subcategorias de uma categoria, dentro do painel dela: lista com
/// ordem, renomear e arquivar, e "Nova subcategoria".
class SubcategorySection extends ConsumerWidget {
  const SubcategorySection({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final subcategories = [
      for (final subcategory
          in ref.watch(subcategoriesProvider).value ?? const <Subcategory>[])
        if (subcategory.categoryId == category.id) subcategory,
    ];
    final usage = ref.watch(categoryUsageProvider).value ?? CategoryUsage.none;
    final actions = CategoryCatalogActions(context, ref);
    final catalog = ref.read(categoryCatalogRepositoryProvider);

    Future<String?> save(Future<void> Function() change) async {
      try {
        await change();
        return null;
      } on Object catch (error) {
        return catalogFailureMessage(
          error,
          fallback: 'Não foi possível salvar a subcategoria. Tente de novo.',
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Subcategorias',
                  style: AppTypography.cardTitle().copyWith(color: colors.ink),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => showSubcategoryNameDialog(
                context,
                title: 'Nova subcategoria em ${category.name}',
                onSave: (name) => save(
                  () => catalog.createSubcategory(
                    category.id,
                    SubcategoryDraft(name: name),
                  ),
                ),
              ),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Nova subcategoria'),
            ),
          ],
        ),
        if (subcategories.isEmpty)
          Text(
            'Opcionais: servem para detalhar a categoria (em Casa: água, '
            'energia, condomínio) e para dar meta a cada uma no Plano.',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        for (final (index, subcategory) in subcategories.indexed)
          _SubcategoryRow(
            subcategory: subcategory,
            transactionCount: usage.transactionsOfSubcategory(subcategory.id),
            canMoveUp: index > 0,
            canMoveDown: index < subcategories.length - 1,
            onRename: () => showSubcategoryNameDialog(
              context,
              title: 'Renomear subcategoria',
              initialName: subcategory.name,
              onSave: (name) => save(
                () => catalog.renameSubcategory(
                  subcategory.id,
                  SubcategoryDraft(name: name),
                ),
              ),
            ),
            onMove: (direction) =>
                actions.moveSubcategory(subcategory, direction),
            onSetArchived: (isArchived) => actions.setSubcategoryArchived(
              subcategory,
              isArchived: isArchived,
            ),
          ),
      ],
    );
  }
}

class _SubcategoryRow extends StatelessWidget {
  const _SubcategoryRow({
    required this.subcategory,
    required this.transactionCount,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onRename,
    required this.onMove,
    required this.onSetArchived,
  });

  final Subcategory subcategory;
  final int transactionCount;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onRename;
  final ValueChanged<MoveDirection> onMove;
  final ValueChanged<bool> onSetArchived;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nameColor = subcategory.isArchived ? colors.muted : colors.ink;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            subcategory.isArchived
                ? '${subcategory.name} (arquivada)'
                : subcategory.name,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body().copyWith(color: nameColor),
          ),
        ),
        Text(
          transactionCount == 1
              ? '1 lançamento'
              : '$transactionCount lançamentos',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
        PopupMenuButton<_SubcategoryAction>(
          tooltip: 'Mais ações de ${subcategory.name}',
          icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
          constraints: const BoxConstraints(minWidth: 180),
          onSelected: (action) => switch (action) {
            _SubcategoryAction.rename => onRename(),
            _SubcategoryAction.moveUp => onMove(MoveDirection.up),
            _SubcategoryAction.moveDown => onMove(MoveDirection.down),
            _SubcategoryAction.archive => onSetArchived(true),
            _SubcategoryAction.unarchive => onSetArchived(false),
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: _SubcategoryAction.rename,
              child: Text('Renomear'),
            ),
            PopupMenuItem(
              value: _SubcategoryAction.moveUp,
              enabled: canMoveUp,
              child: const Text('Subir'),
            ),
            PopupMenuItem(
              value: _SubcategoryAction.moveDown,
              enabled: canMoveDown,
              child: const Text('Descer'),
            ),
            if (subcategory.isArchived)
              const PopupMenuItem(
                value: _SubcategoryAction.unarchive,
                child: Text('Desarquivar'),
              )
            else
              const PopupMenuItem(
                value: _SubcategoryAction.archive,
                child: Text('Arquivar'),
              ),
          ],
        ),
      ],
    );
  }
}
