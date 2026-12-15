import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../ui/category_picker.dart';
import '../categorias/categories_provider.dart';

/// Código da classificação cujas categorias são os "tipos" de projeto.
const projectCategoryGroupCode = 'projetos';

/// Projetos de vida da família, atualizados a cada gravação.
final projectsProvider = StreamProvider<List<Project>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

/// Os tipos de projeto: categorias da classificação Projetos (inclusive as
/// arquivadas, para um projeto antigo continuar mostrando o seu tipo).
final projectTypeCategoriesProvider = Provider<List<Category>>((ref) {
  final categories = ref.watch(categoriesProvider).value ?? const [];
  return [
    for (final category in categories)
      if (category.group.code == projectCategoryGroupCode) category,
  ];
});

/// Os tipos de projeto como a bolha de categoria mostra, pelo id.
final projectTypeOptionsProvider = Provider<Map<String, CategoryOption>>(
  (ref) => {
    for (final category in ref.watch(projectTypeCategoriesProvider))
      category.id: categoryOptionOf(category),
  },
);
