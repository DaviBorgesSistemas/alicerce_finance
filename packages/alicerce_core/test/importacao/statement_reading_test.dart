import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

StatementEntry _entry(int day, int cents) => StatementEntry(
  date: DateTime(2026, 12, day),
  amount: Money.fromCents(cents),
  description: 'Lançamento $day',
);

void main() {
  final reading = StatementReading(
    source: StatementSource.csv,
    profileName: 'Nubank (conta)',
    entries: [_entry(9, -2500), _entry(5, 350000), _entry(20, -1000)],
  );

  test('soma entradas e saídas separadamente', () {
    expect(reading.totalIncome, const Money.fromCents(350000));
    expect(reading.totalExpense, const Money.fromCents(-3500));
  });

  test('o período vai da menor à maior data, em qualquer ordem', () {
    final (first, last) = reading.period!;

    expect(first, DateTime(2026, 12, 5));
    expect(last, DateTime(2026, 12, 20));
  });

  test('sem lançamentos não há período e os totais são zero', () {
    const empty = StatementReading(
      source: StatementSource.ofx,
      profileName: 'OFX',
      entries: [],
    );

    expect(empty.isEmpty, isTrue);
    expect(empty.period, isNull);
    expect(empty.totalIncome, Money.zero);
    expect(empty.totalExpense, Money.zero);
  });
}
