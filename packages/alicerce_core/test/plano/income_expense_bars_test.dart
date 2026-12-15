import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  final categories = [salario, mercado, alimentacao, fatura, tesouro];
  final summary = PlanSummary.of(categories, {
    salario.id: values(1500000, 1500000),
    mercado.id: values(150000, 120000),
    alimentacao.id: values(80000, 60000),
    fatura.id: values(320000, 320000),
    tesouro.id: values(100000, 200000),
  });

  test('"Atual" usa as médias: renda e gastos por classificação', () {
    final bars = IncomeExpenseBars.of(summary, PlanBasis.average);

    expect(bars.income, const Money.fromCents(1500000));
    expect(
      [for (final segment in bars.segments) segment.group.name],
      ['Despesas obrigatórias', 'Investimentos'],
    );
    expect(bars.segments.first.amount, const Money.fromCents(230000));
    expect(bars.expense, const Money.fromCents(330000));
  });

  test('"Com metas" usa as metas', () {
    final bars = IncomeExpenseBars.of(summary, PlanBasis.goal);

    expect(bars.segments.first.amount, const Money.fromCents(180000));
    expect(bars.expense, const Money.fromCents(380000));
  });

  test('a parte de cada classificação nos gastos', () {
    final bars = IncomeExpenseBars.of(summary, PlanBasis.goal);

    expect(bars.shareOf(bars.segments.last), closeTo(200000 / 380000, 1e-9));
  });

  test('classificação sem valor não vira bloco', () {
    final onlyIncome = PlanSummary.of(categories, {
      salario.id: values(800000, 800000),
      mercado.id: values(150000, 0),
    });

    final bars = IncomeExpenseBars.of(onlyIncome, PlanBasis.goal);

    expect(bars.segments, isEmpty);
    expect(bars.isEmpty, isFalse);
  });

  test('plano vazio fica vazio', () {
    final bars = IncomeExpenseBars.of(
      PlanSummary.of(categories, const {}),
      PlanBasis.average,
    );

    expect(bars.isEmpty, isTrue);
    expect(
      bars.shareOf(const ExpenseSegment(group: renda, amount: Money.zero)),
      0,
    );
  });
}
