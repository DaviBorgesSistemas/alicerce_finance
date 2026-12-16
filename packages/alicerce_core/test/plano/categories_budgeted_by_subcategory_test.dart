import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'plano_fixtures.dart';

void main() {
  const water = Subcategory(id: 'agua', categoryId: 'casa', name: 'Água');
  const light = Subcategory(id: 'luz', categoryId: 'casa', name: 'Energia');
  const dining = Subcategory(id: 'fora', categoryId: 'lazer', name: 'Jantar');

  BudgetHistory historyOf(Map<String, BudgetValues> valuesBySubcategory) =>
      BudgetHistory.ofSubcategories([
        for (final MapEntry(:key, :value) in valuesBySubcategory.entries)
          SubcategoryBudgetEntry(
            subcategoryId: key,
            effectiveMonth: Month(2026, 6),
            values: value,
          ),
      ]);

  group('categoryIdsBudgetedBySubcategory', () {
    test('é a categoria de qualquer subcategoria com valor no mês', () {
      final result = categoryIdsBudgetedBySubcategory(
        subcategories: [water, light, dining],
        subcategoryHistory: historyOf({'agua': values(9000, 8000)}),
        month: Month(2026, 12),
      );

      expect(result, {'casa'});
    });

    test('subcategoria zerada não conta', () {
      final result = categoryIdsBudgetedBySubcategory(
        subcategories: [water],
        subcategoryHistory: historyOf({'agua': BudgetValues.zero}),
        month: Month(2026, 12),
      );

      expect(result, isEmpty);
    });

    test(
      'antes da primeira versão, nenhuma categoria vem das subcategorias',
      () {
        final result = categoryIdsBudgetedBySubcategory(
          subcategories: [water],
          subcategoryHistory: historyOf({'agua': values(9000, 8000)}),
          month: Month(2026, 5),
        );

        expect(result, isEmpty);
      },
    );
  });
}
