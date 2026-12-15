import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('média e meta zeradas ou positivas podem ser gravadas', () {
    const draft = CategoryBudgetDraft(
      categoryId: 'mercado',
      values: BudgetValues(average: Money.fromCents(150000), goal: Money.zero),
    );

    expect(draft.problems(), isEmpty);
  });

  test('média e meta negativas são recusadas com mensagem', () {
    const draft = CategoryBudgetDraft(
      categoryId: 'mercado',
      values: BudgetValues(
        average: Money.fromCents(-1),
        goal: Money.fromCents(-1),
      ),
    );

    expect(draft.problems(), [
      'A média não pode ser negativa.',
      'A meta não pode ser negativa.',
    ]);
  });
}
