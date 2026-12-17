import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const billingDays = BillingDays(closingDay: 10, dueDay: 15);
  final december = Month(2026, 12);
  final january = Month(2027, 1);

  StatementEntry entry(int day, int cents, {String description = 'Compra'}) =>
      StatementEntry(
        date: DateTime(2026, 12, day),
        amount: Money.fromCents(cents),
        description: description,
      );

  StatementFilePeriod period({Money? balanceDue}) => StatementFilePeriod(
    firstDay: DateTime(2026, 12, 10),
    lastDay: DateTime(2027, 1, 10),
    balanceDue: balanceDue,
  );

  test('compra do dia do fechamento segue o período do arquivo', () {
    final purchase = [entry(10, -550)];

    final byFile = placeOnCardStatements(
      purchase,
      billingDays: billingDays,
      period: period(),
    );
    final byDate = placeOnCardStatements(purchase, billingDays: billingDays);

    expect(byFile.single.month, january);
    expect(byDate.single.month, december);
  });

  test('período que não é o de uma fatura é ignorado', () {
    final lastMonths = StatementFilePeriod(
      firstDay: DateTime(2026, 10, 1),
      lastDay: DateTime(2026, 12, 17),
    );

    expect(lastMonths.statementMonthFor(billingDays), isNull);
  });

  test('o saldo mostra qual pagamento já foi descontado desta fatura', () {
    final placements = placeOnCardStatements(
      [
        entry(10, -134719),
        entry(11, 3800, description: 'Pagamento recebido'),
        entry(11, 298337, description: 'Pagamento recebido'),
      ],
      billingDays: billingDays,
      period: period(balanceDue: const Money.fromCents(130919)),
    );

    expect(placements.map((placement) => placement.isPayment), [
      false,
      true,
      true,
    ]);
    expect(placements.map((placement) => placement.month), [
      january,
      january,
      december,
    ]);
  });

  test('estorno de compra não é pagamento', () {
    final placements = placeOnCardStatements([
      entry(12, 5000, description: 'Estorno Amazon'),
    ], billingDays: billingDays);

    expect(placements.single.isPayment, isFalse);
    expect(placements.single.month, january);
  });

  test('vencimento informado vale se os lançamentos cabem na fatura', () {
    StatementFilePeriod due(Month month) => StatementFilePeriod(
      firstDay: DateTime(2026, 12, 10),
      lastDay: DateTime(2026, 12, 16),
      dueMonth: month,
    );

    expect(due(january).statementMonthFor(billingDays), january);
    expect(due(december).statementMonthFor(billingDays), isNull);
  });
}
