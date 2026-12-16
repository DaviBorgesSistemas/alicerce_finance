import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/state/when_all_loaded.dart';
import 'categories_provider.dart';

/// Tudo o que a tela Categorias mostra, já separado por classificação.
final class CategoryCatalog {
  const CategoryCatalog({
    required this.groups,
    required this.categories,
    required this.subcategories,
    required this.usage,
  });

  final List<CategoryGroup> groups;
  final List<Category> categories;
  final List<Subcategory> subcategories;
  final CategoryUsage usage;

  /// Categorias da classificação, na ordem do cadastro (as arquivadas ficam
  /// no lugar delas).
  List<Category> categoriesOf(CategoryGroup group) => [
    for (final category in categories)
      if (category.group.id == group.id) category,
  ];

  List<Subcategory> subcategoriesOf(String categoryId) => [
    for (final subcategory in subcategories)
      if (subcategory.categoryId == categoryId) subcategory,
  ];

  /// Classificações que recebem categorias da família (a neutra não).
  List<CategoryGroup> get groupsAcceptingCategories => [
    for (final group in groups)
      if (group.acceptsFamilyCategories) group,
  ];

  /// Nenhuma categoria cadastrada em nenhuma classificação.
  bool get hasNoCategories => categories.isEmpty;
}

/// O cadastro completo, carregado das quatro fontes ao mesmo tempo.
final categoryCatalogProvider = Provider<AsyncValue<CategoryCatalog>>((ref) {
  final groups = ref.watch(categoryGroupsProvider);
  final categories = ref.watch(categoriesProvider);
  final subcategories = ref.watch(subcategoriesProvider);
  final usage = ref.watch(categoryUsageProvider);
  return whenAllLoaded(
    [groups, categories, subcategories, usage],
    () => CategoryCatalog(
      groups: groups.requireValue,
      categories: categories.requireValue,
      subcategories: subcategories.requireValue,
      usage: usage.requireValue,
    ),
  );
});
