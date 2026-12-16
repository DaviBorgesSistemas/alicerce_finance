import '../categorias/subcategory.dart';
import '../shared/month.dart';
import 'budget_history.dart';

/// As categorias cujo plano vem das subcategorias em [month]: as que têm ao
/// menos uma subcategoria com média ou meta (ADR 0013). A média e a meta
/// dessas categorias são a soma das subcategorias; para mudá-las, mude as
/// subcategorias.
///
/// [subcategoryHistory] é o [BudgetHistory.ofSubcategories].
Set<String> categoryIdsBudgetedBySubcategory({
  required Iterable<Subcategory> subcategories,
  required BudgetHistory subcategoryHistory,
  required Month month,
}) => {
  for (final subcategory in subcategories)
    if (!subcategoryHistory.valuesIn(subcategory.id, month).isZero)
      subcategory.categoryId,
};
