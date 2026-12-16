import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'plano_fixtures.dart';

void main() {
  test('a versão da subcategoria vale do mês dela em diante', () {
    final history = BudgetHistory.ofSubcategories([
      SubcategoryBudgetEntry(
        subcategoryId: 'agua',
        effectiveMonth: Month(2026, 3),
        values: values(9000, 8000),
      ),
      SubcategoryBudgetEntry(
        subcategoryId: 'agua',
        effectiveMonth: Month(2026, 9),
        values: values(11000, 10000),
      ),
    ]);

    expect(history.valuesIn('agua', Month(2026, 2)), BudgetValues.zero);
    expect(history.valuesIn('agua', Month(2026, 8)), values(9000, 8000));
    expect(history.valuesIn('agua', Month(2026, 12)), values(11000, 10000));
  });

  test('o rascunho recusa média ou meta negativa', () {
    final draft = SubcategoryBudgetDraft(
      subcategoryId: 'agua',
      values: values(-1, -2),
    );

    expect(draft.problems(), hasLength(2));
  });
}
