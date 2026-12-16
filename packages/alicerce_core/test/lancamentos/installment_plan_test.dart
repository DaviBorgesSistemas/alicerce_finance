import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  // Fecha dia 5, vence dia 15: compra de 10/12 entra na fatura de janeiro.
  const closesOn5DueOn15 = BillingDays(closingDay: 5, dueDay: 15);

  TransactionDraft purchase({
    required int cents,
    required DateTime date,
    PaymentMeans means = platinum,
    int installmentCount = 1,
    Month? statementMonth,
  }) => TransactionDraft(
    direction: TransactionDirection.expense,
    amount: Money.fromCents(cents),
    date: date,
    means: means,
    merchant: 'Loja de móveis',
    installmentCount: installmentCount,
    statementMonth: statementMonth,
  );

  test('compra à vista na conta vira um lançamento, sem fatura', () {
    final planned = planTransactions(
      purchase(cents: 45990, date: DateTime(2026, 12, 13), means: nubank),
    );

    expect(planned, hasLength(1));
    expect(planned.single.amount, const Money.fromCents(-45990));
    expect(planned.single.statementMonth, isNull);
    expect(planned.single.installmentNumber, isNull);
  });

  test('compra à vista no cartão entra na fatura pela data', () {
    final planned = planTransactions(
      purchase(cents: 45990, date: DateTime(2026, 12, 10)),
      billingDays: closesOn5DueOn15,
    );

    expect(planned.single.statementMonth, Month(2027, 1));
  });

  test('a fatura escolhida à mão vale no lugar da calculada', () {
    final planned = planTransactions(
      purchase(
        cents: 45990,
        date: DateTime(2026, 12, 10),
        statementMonth: Month(2027, 2),
      ),
      billingDays: closesOn5DueOn15,
    );

    expect(planned.single.statementMonth, Month(2027, 2));
  });

  test('R\$ 100,00 em 3 vezes: os centavos que sobram vão na primeira', () {
    final planned = planTransactions(
      purchase(cents: 10000, date: DateTime(2026, 12, 10), installmentCount: 3),
      billingDays: closesOn5DueOn15,
    );

    expect(planned.map((entry) => entry.amount.cents), [-3334, -3333, -3333]);
    expect(Money.sum(planned.map((entry) => entry.amount)).cents, -10000);
  });

  test('cada parcela vai um mês adiante, na data e na fatura', () {
    final planned = planTransactions(
      purchase(cents: 30000, date: DateTime(2026, 12, 10), installmentCount: 3),
      billingDays: closesOn5DueOn15,
    );

    expect(planned.map((entry) => entry.date), [
      DateTime(2026, 12, 10),
      DateTime(2027, 1, 10),
      DateTime(2027, 2, 10),
    ]);
    expect(planned.map((entry) => entry.statementMonth), [
      Month(2027, 1),
      Month(2027, 2),
      Month(2027, 3),
    ]);
    expect(planned.map((entry) => entry.installmentNumber), [1, 2, 3]);
    expect(planned.every((entry) => entry.installmentTotal == 3), isTrue);
  });

  test('compra no dia 31 cai no último dia dos meses curtos', () {
    final planned = planTransactions(
      purchase(cents: 30000, date: DateTime(2027, 1, 31), installmentCount: 3),
      billingDays: closesOn5DueOn15,
    );

    expect(planned.map((entry) => entry.date), [
      DateTime(2027, 1, 31),
      DateTime(2027, 2, 28),
      DateTime(2027, 3, 31),
    ]);
  });

  test('cartão sem os dias da fatura é recusado', () {
    expect(
      () =>
          planTransactions(purchase(cents: 1000, date: DateTime(2026, 12, 10))),
      throwsArgumentError,
    );
  });
}
