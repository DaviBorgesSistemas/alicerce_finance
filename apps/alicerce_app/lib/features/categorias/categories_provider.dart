import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../ui/category_picker.dart';
import '../../ui/hex_color.dart';

/// Categorias da família (inclusive as arquivadas), atualizadas a cada
/// mudança.
final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// A categoria como o seletor e a bolha de categoria mostram.
CategoryOption categoryOptionOf(Category category) => CategoryOption(
  id: category.id,
  name: category.name,
  description: category.description,
  iconName: category.iconName,
  groupName: category.group.name,
  groupColor: colorFromHex(category.group.colorHex),
);

/// As categorias que podem ser escolhidas: as arquivadas ficam fora.
List<CategoryOption> selectableCategoryOptions(List<Category> categories) => [
  for (final category in categories)
    if (!category.isArchived) categoryOptionOf(category),
];
