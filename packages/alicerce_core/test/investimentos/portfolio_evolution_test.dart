import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

InvestmentBalance point(String investmentId, DateTime date, int cents) =>
    InvestmentBalance(
      investmentId: investmentId,
      date: date,
      balance: Money.fromCents(cents),
    );

void main() {
  test('cada mês vale o último saldo de cada ativo até o fim dele', () {
    final history = [
      point('tesouro', DateTime(2026, 10, 5), 1000000),
      point('tesouro', DateTime(2026, 11, 20), 1050000),
      point('cdb', DateTime(2026, 11, 2), 200000),
    ];

    final evolution = portfolioEvolution(
      history,
      through: Month(2026, 12),
      months: 3,
    );

    expect(evolution.map((item) => item.month.toString()), [
      '2026-10',
      '2026-11',
      '2026-12',
    ]);
    expect(evolution.map((item) => item.total.cents), [
      1000000,
      1250000,
      1250000,
    ]);
  });

  test('começa no primeiro mês com saldo registrado', () {
    final history = [point('tesouro', DateTime(2026, 11, 20), 1000000)];

    final evolution = portfolioEvolution(
      history,
      through: Month(2026, 12),
      months: 12,
    );

    expect(evolution.map((item) => item.month.toString()), [
      '2026-11',
      '2026-12',
    ]);
  });

  test('o saldo mais recente do mês vence quando há dois pontos no mês', () {
    final history = [
      point('tesouro', DateTime(2026, 12, 1), 1000000),
      point('tesouro', DateTime(2026, 12, 10), 1020000),
    ];

    final evolution = portfolioEvolution(history, through: Month(2026, 12));

    expect(evolution.single.total, const Money.fromCents(1020000));
  });

  test('sem histórico não há evolução', () {
    expect(portfolioEvolution(const [], through: Month(2026, 12)), isEmpty);
  });
}
