import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  final categories = [salario, mercado, alimentacao, fatura, tesouro];

  test('renda e gastos médios somam as médias; investimento é gasto', () {
    final summary = PlanSummary.of(categories, {
      salario.id: values(1500699, 1500699),
      mercado.id: values(150000, 120000),
      alimentacao.id: values(80000, 60000),
      tesouro.id: values(100000, 100000),
    });

    expect(summary.averageIncome, const Money.fromCents(1500699));
    expect(summary.averageExpense, const Money.fromCents(330000));
    expect(summary.balance, const Money.fromCents(1170699));
  });

  test('gastando mais do que ganha, o saldo do plano fica negativo', () {
    final summary = PlanSummary.of(categories, {
      salario.id: values(500000, 500000),
      mercado.id: values(650000, 500000),
    });

    expect(summary.balance, const Money.fromCents(-150000));
  });

  test('soma média e meta por classificação, sem a neutra', () {
    final summary = PlanSummary.of(categories, {
      mercado.id: values(150000, 120000),
      alimentacao.id: values(80000, 60000),
      fatura.id: values(320000, 320000),
    });

    expect(
      [for (final group in summary.groups) group.group.name],
      ['Renda', 'Despesas obrigatórias', 'Investimentos'],
    );
    expect(summary.groups[1].values, values(230000, 180000));
    expect(summary.groups[0].values, BudgetValues.zero);
  });

  test('categoria arquivada fora do plano não entra', () {
    const antiga = Category(
      id: 'c-antiga',
      name: 'Antiga',
      group: investimentos,
      isArchived: true,
    );

    final summary = PlanSummary.of([antiga], const {});

    expect(summary.groups, isEmpty);
  });
}
