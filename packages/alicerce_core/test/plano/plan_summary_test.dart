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
  test('soma as metas de renda e de gastos', () {
    final summary = PlanSummary.of(categories, {
      salario.id: values(1500699, 1600000),
      mercado.id: values(150000, 120000),
      tesouro.id: values(100000, 150000),
    });

    expect(summary.goalIncome, const Money.fromCents(1600000));
    expect(summary.goalExpense, const Money.fromCents(270000));
  });

  test(
    'economia ao cumprir as metas soma média − meta quando a meta é menor',
    () {
      final summary = PlanSummary.of(categories, {
        mercado.id: values(150000, 120000),
        alimentacao.id: values(80000, 60000),
      });

      expect(summary.goalSavings, const Money.fromCents(50000));
      expect(summary.annualGoalSavings, const Money.fromCents(600000));
    },
  );

  test('meta acima da média não desconta da economia', () {
    final summary = PlanSummary.of(categories, {
      mercado.id: values(150000, 120000),
      alimentacao.id: values(80000, 90000),
    });

    expect(summary.goalSavings, const Money.fromCents(30000));
  });

  test('investir menos que a média não conta como economia', () {
    final summary = PlanSummary.of(categories, {
      tesouro.id: values(100000, 50000),
      salario.id: values(800000, 700000),
    });

    expect(summary.goalSavings, Money.zero);
  });
}
