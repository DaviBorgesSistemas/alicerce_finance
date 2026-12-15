import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  BudgetValues values(int averageCents, int goalCents) => BudgetValues(
    average: Money.fromCents(averageCents),
    goal: Money.fromCents(goalCents),
  );

  BudgetEntry version(String categoryId, Month month, BudgetValues values) =>
      BudgetEntry(
        categoryId: categoryId,
        effectiveMonth: month,
        values: values,
      );

  final history = BudgetHistory([
    version('mercado', Month(2026, 3), values(150000, 120000)),
    version('mercado', Month(2026, 1), values(140000, 140000)),
    version('lazer', Month(2026, 2), values(50000, 30000)),
    version('lazer', Month(2026, 6), BudgetValues.zero),
  ]);

  test('antes da primeira versão, a categoria está fora do plano', () {
    expect(history.valuesIn('mercado', Month(2025, 12)), BudgetValues.zero);
  });

  test('vale a versão mais recente até o mês', () {
    expect(history.valuesIn('mercado', Month(2026, 2)), values(140000, 140000));
    expect(history.valuesIn('mercado', Month(2026, 3)), values(150000, 120000));
    expect(
      history.valuesIn('mercado', Month(2026, 12)),
      values(150000, 120000),
    );
  });

  test('mudar a meta em março não altera janeiro', () {
    expect(history.valuesIn('mercado', Month(2026, 1)), values(140000, 140000));
  });

  test('versão zerada tira a categoria do plano daquele mês em diante', () {
    expect(history.allValuesIn(Month(2026, 5)).keys, ['mercado', 'lazer']);
    expect(history.allValuesIn(Month(2026, 6)).keys, ['mercado']);
  });

  test('no ano, cada mês conta com a versão que valia nele', () {
    final year = PlanPeriod.annual.monthsAround(Month(2026, 7));

    // Mercado: 2 meses a R$ 1.400 e 10 meses a R$ 1.500 de média.
    expect(
      history.sumOver('mercado', year),
      values(2 * 140000 + 10 * 150000, 2 * 140000 + 10 * 120000),
    );
  });
}
