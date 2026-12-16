import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_sizes.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../category_catalog.dart';
import '../category_catalog_actions.dart';
import 'category_form.dart';
import 'group_card.dart';
import 'group_form.dart';

/// O corpo da tela: carregando, erro, vazio ou os cartões das
/// classificações, em duas colunas quando cabe.
class CategoriesContent extends ConsumerWidget {
  const CategoriesContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(categoryCatalogProvider);
    return switch (catalog) {
      AsyncError() => AppCard(
        child: LoadError(
          message: 'Não foi possível carregar as categorias.',
          onRetry: () => ref.invalidate(categoryCatalogProvider),
        ),
      ),
      AsyncData(:final value) when value.groups.isEmpty => AppCard(
        child: EmptyState(
          icon: LucideIcons.tags,
          message:
              'Nenhuma classificação cadastrada. Crie a primeira para '
              'organizar os lançamentos.',
          action: FilledButton.icon(
            onPressed: () => showGroupForm(context),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Nova classificação'),
          ),
        ),
      ),
      AsyncData(:final value) => _GroupCards(catalog: value),
      _ => const AppCard(child: SkeletonLines()),
    };
  }
}

class _GroupCards extends ConsumerWidget {
  const _GroupCards({required this.catalog});

  final CategoryCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = CategoryCatalogActions(context, ref);
    final groups = catalog.groups;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= AppSizes.twoColumnsMinWidth
            ? 2
            : 1;
        final cardWidth =
            (constraints.maxWidth - AppSizes.gridGap * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSizes.gridGap,
          runSpacing: AppSizes.gridGap,
          children: [
            for (final (index, group) in groups.indexed)
              SizedBox(
                width: cardWidth,
                child: GroupCard(
                  group: group,
                  catalog: catalog,
                  isFirst: index == 0,
                  isLast: index == groups.length - 1,
                  onEditGroup: () => showGroupForm(context, existing: group),
                  onMoveGroup: (direction) =>
                      actions.moveGroup(group, direction),
                  onDeleteGroup: () => actions.deleteGroup(group),
                  onAddCategory: () =>
                      showCategoryForm(context, initialGroupId: group.id),
                  onEditCategory: (category) =>
                      showCategoryForm(context, existing: category),
                  onMoveCategory: actions.moveCategory,
                  onSetCategoryArchived: actions.setCategoryArchived,
                ),
              ),
          ],
        );
      },
    );
  }
}
