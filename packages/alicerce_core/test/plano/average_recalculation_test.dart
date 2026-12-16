import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  final categories = [salario, mercado, alimentacao, fatura, tesouro];

  AverageRecalculation recalculate({
    Map<String, BudgetValues> currentValues = const {},
    required Map<String, int> spentCents,
    List<Category>? categoriesInUse,
    Set<String> budgetedBySubcategory = const {},
  }) => AverageRecalculation.of(
    firstMonth: Month(2026, 9),
    lastMonth: Month(2026, 11),
    categories: categoriesInUse ?? categories,
    currentValues: currentValues,
    categoryIdsBudgetedBySubcategory: budgetedBySubcategory,
    spending: {
      for (final MapEntry(:key, :value) in spentCents.entries)
        key: Money.fromCents(value),
    },
  );

  Map<String, BudgetValues> draftsById(AverageRecalculation recalculation) => {
    for (final draft in recalculation.drafts) draft.categoryId: draft.values,
  };

  test('categoria com valores por subcategoria fica como está', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(150000, 120000)},
      spentCents: {mercado.id: 459000},
      budgetedBySubcategory: {mercado.id},
    );

    expect(recalculation.drafts, isEmpty);
  });

  test('categoria com valores por subcategoria fica como está', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(150000, 120000)},
      spentCents: {mercado.id: 459000},
      budgetedBySubcategory: {mercado.id},
    );

    expect(recalculation.drafts, isEmpty);
  });

  test('em dezembro, usa de setembro a novembro', () {
    final months = AverageRecalculation.monthsBefore(Month(2026, 12));

    expect(months.from, Month(2026, 9));
    expect(months.to, Month(2026, 11));
  });

  test('em janeiro, volta para os meses do ano anterior', () {
    final months = AverageRecalculation.monthsBefore(Month(2027, 1));

    expect(months.from, Month(2026, 10));
    expect(months.to, Month(2026, 12));
  });

  test('a média é o gasto dos 3 meses dividido por 3', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(150000, 120000)},
      spentCents: {mercado.id: 459000},
    );

    expect(draftsById(recalculation)[mercado.id], values(153000, 120000));
  });

  test('arredonda ao centavo, a metade para cima', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(1, 0), alimentacao.id: values(1, 0)},
      spentCents: {mercado.id: 100000, alimentacao.id: 100001},
    );

    final drafts = draftsById(recalculation);
    expect(drafts[mercado.id]!.average, const Money.fromCents(33333));
    expect(drafts[alimentacao.id]!.average, const Money.fromCents(33334));
  });

  test('na renda, a média é o que entrou', () {
    final recalculation = recalculate(
      currentValues: {salario.id: values(1400000, 1400000)},
      spentCents: {salario.id: -4502097},
    );

    expect(draftsById(recalculation)[salario.id], values(1500699, 1400000));
  });

  test('investimento entra como gasto', () {
    final recalculation = recalculate(
      currentValues: {tesouro.id: values(50000, 100000)},
      spentCents: {tesouro.id: 300000},
    );

    expect(draftsById(recalculation)[tesouro.id], values(100000, 100000));
  });

  test('categoria nova no plano começa com a meta igual à média', () {
    final recalculation = recalculate(spentCents: {alimentacao.id: 240000});

    expect(draftsById(recalculation)[alimentacao.id], values(80000, 80000));
  });

  test('meta zerada de quem já está no plano continua zerada', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(150000, 0)},
      spentCents: {mercado.id: 300000},
    );

    expect(draftsById(recalculation)[mercado.id], values(100000, 0));
  });

  test('estornos maiores que o gasto deixam a média em zero', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(150000, 120000)},
      spentCents: {mercado.id: -5000},
    );

    expect(draftsById(recalculation)[mercado.id], values(0, 120000));
  });

  test('a neutra fica de fora', () {
    final recalculation = recalculate(spentCents: {fatura.id: 960000});

    expect(recalculation.drafts, isEmpty);
    expect(recalculation.hasSpending, isFalse);
  });

  test('categoria sem lançamentos no período fica como está', () {
    final recalculation = recalculate(
      currentValues: {
        mercado.id: values(150000, 120000),
        alimentacao.id: values(80000, 60000),
      },
      spentCents: {mercado.id: 459000},
    );

    expect(draftsById(recalculation).keys, [mercado.id]);
  });

  test('média que já está igual não entra nas mudanças', () {
    final recalculation = recalculate(
      currentValues: {mercado.id: values(153000, 120000)},
      spentCents: {mercado.id: 459000},
    );

    expect(recalculation.drafts, isEmpty);
    expect(recalculation.hasSpending, isTrue);
  });

  test('arquivada só é recalculada se já estiver no plano', () {
    const antiga = Category(
      id: 'c-antiga',
      name: 'Antiga',
      group: obrigatorias,
      isArchived: true,
    );
    const outraAntiga = Category(
      id: 'c-outra-antiga',
      name: 'Outra antiga',
      group: obrigatorias,
      isArchived: true,
    );

    final recalculation = recalculate(
      categoriesInUse: [antiga, outraAntiga],
      currentValues: {antiga.id: values(10000, 10000)},
      spentCents: {antiga.id: 60000, outraAntiga.id: 60000},
    );

    expect(draftsById(recalculation), {antiga.id: values(20000, 10000)});
  });
}
