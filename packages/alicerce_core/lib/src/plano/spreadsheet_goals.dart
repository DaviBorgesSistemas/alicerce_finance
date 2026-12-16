import '../categorias/category.dart';
import '../importacao/category_name_matcher.dart';
import '../shared/money.dart';
import '../shared/search_text.dart';

/// Uma linha da aba "Metas" da planilha: o nome (classificação, categoria
/// ou subcategoria) e a meta mensal, se a célula tem valor.
final class SpreadsheetGoalRow {
  const SpreadsheetGoalRow({required this.name, this.goal});

  final String name;
  final Money? goal;
}

/// O que se lê das abas "Metas" e "Subcategorias" da planilha.
final class SpreadsheetGoals {
  const SpreadsheetGoals({
    required this.rows,
    required this.subcategoryNamesByCategoryName,
  });

  /// As linhas da aba "Metas", na ordem da planilha.
  final List<SpreadsheetGoalRow> rows;

  /// As subcategorias de cada categoria, pelo nome da categoria escrito no
  /// cabeçalho da aba "Subcategorias". A aba "Metas" não diz quem é
  /// subcategoria de quem; esta diz.
  final Map<String, List<String>> subcategoryNamesByCategoryName;
}

/// O que a aba "Metas" vai mudar no plano, já ligado às categorias do
/// Alicerce.
final class GoalsImportPlan {
  const GoalsImportPlan({
    required this.categoryGoals,
    required this.subcategoryGoals,
    required this.unmatchedNames,
  });

  /// Meta por id de categoria, para categorias sem meta por subcategoria.
  final Map<String, Money> categoryGoals;

  /// Meta por nome de subcategoria (como escrito na planilha), agrupada pelo
  /// id da categoria dela. A subcategoria pode ainda não existir no
  /// Alicerce: quem aplica o plano cria as que faltam.
  final Map<String, Map<String, Money>> subcategoryGoals;

  /// Nomes com valor que não existem no Alicerce (ex.: "DAS"), na ordem da
  /// planilha. O valor deles não é importado.
  final List<String> unmatchedNames;

  int get goalCount =>
      categoryGoals.length +
      subcategoryGoals.values.fold(0, (sum, goals) => sum + goals.length);

  bool get isEmpty => goalCount == 0;
}

/// Liga as linhas da aba "Metas" às [categories].
///
/// A aba é uma lista em níveis, sem coluna que diga qual é qual: uma
/// classificação ("Despesas obrigatórias"), suas categorias e, abaixo de cada
/// categoria, as subcategorias. Quem é quem vem do Alicerce e da própria
/// planilha: o nome de uma classificação abre um grupo; dentro dele, um nome
/// que a aba "Subcategorias" lista para a categoria atual é subcategoria
/// dela, e qualquer outro que case com uma categoria do grupo é categoria.
/// Linhas sem valor só servem para situar o nível.
///
/// Meta por subcategoria vence a da categoria (a categoria passa a ser a
/// soma das subcategorias, ADR 0013).
GoalsImportPlan planGoalsImport({
  required SpreadsheetGoals goals,
  required Iterable<Category> categories,
}) {
  final categoryGoals = <String, Money>{};
  final subcategoryGoals = <String, Map<String, Money>>{};
  final unmatchedNames = <String>[];
  final subcategoryKeysOfCategory = <String, Set<String>>{};
  String? groupName;
  Category? currentCategory;

  Set<String> subcategoryKeysOf(Category category) =>
      subcategoryKeysOfCategory[category.id] ??= {
        for (final MapEntry(:key, :value)
            in goals.subcategoryNamesByCategoryName.entries)
          if (matchCategoryByName(
                categories,
                classificationName: category.group.name,
                categoryName: key,
              )?.id ==
              category.id)
            for (final name in value) normalizeForSearch(name),
      };

  for (final row in goals.rows) {
    final goal = row.goal;
    if (isClassificationName(categories, row.name)) {
      groupName = row.name;
      currentCategory = null;
      final groupCategory = matchCategoryByName(
        categories,
        classificationName: row.name,
      );
      if (groupCategory != null && goal != null) {
        categoryGoals[groupCategory.id] = goal;
      }
      continue;
    }

    final category = currentCategory;
    if (category != null &&
        subcategoryKeysOf(category).contains(normalizeForSearch(row.name))) {
      if (goal != null) {
        (subcategoryGoals[category.id] ??= {})[row.name.trim()] = goal;
      }
      continue;
    }

    final matched = matchCategoryByName(
      categories,
      classificationName: groupName,
      categoryName: row.name,
    );
    if (matched != null) {
      currentCategory = matched;
      if (goal != null) categoryGoals[matched.id] = goal;
      continue;
    }

    if (goal != null && !goal.isZero) unmatchedNames.add(row.name.trim());
  }

  for (final categoryId in subcategoryGoals.keys) {
    categoryGoals.remove(categoryId);
  }
  return GoalsImportPlan(
    categoryGoals: categoryGoals,
    subcategoryGoals: subcategoryGoals,
    unmatchedNames: unmatchedNames,
  );
}
