import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('soma entradas e saídas do mês', () {
    final summary = MonthSummary.of([
      transaction('t1', cents: 850000, categoryId: salario.id),
      transaction('t2', cents: -45990, categoryId: mercado.id),
      transaction('t3', cents: -12000, categoryId: alimentacao.id),
    ], categoriesById);

    expect(summary.income, const Money.fromCents(850000));
    expect(summary.expense, const Money.fromCents(57990));
    expect(summary.net, const Money.fromCents(792010));
  });

  test('neutros e transferências ficam fora dos totais', () {
    final summary = MonthSummary.of([
      transaction('t1', cents: -320000, categoryId: fatura.id),
      transaction('t2', cents: -150000, transferId: 'tr-1'),
      transaction('t3', cents: 150000, transferId: 'tr-1'),
      transaction('t4', cents: -4599, categoryId: mercado.id),
    ], categoriesById);

    expect(summary.income, Money.zero);
    expect(summary.expense, const Money.fromCents(4599));
  });

  test('sem categoria conta pelo sinal do valor', () {
    final summary = MonthSummary.of([
      transaction('t1', cents: -2500),
      transaction('t2', cents: 10000),
    ], categoriesById);

    expect(summary.income, const Money.fromCents(10000));
    expect(summary.expense, const Money.fromCents(2500));
  });
}
