import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('lê e grava no formato do banco', () {
    expect(Month.parse('2026-12'), Month(2026, 12));
    expect(Month(2026, 3).toString(), '2026-03');
  });

  test('formato inválido lança FormatException', () {
    expect(() => Month.parse('2026-13'), throwsFormatException);
    expect(() => Month.parse('12/2026'), throwsFormatException);
  });

  test('avança e volta atravessando o ano', () {
    expect(Month(2026, 12).next, Month(2027, 1));
    expect(Month(2026, 1).previous, Month(2025, 12));
    expect(Month(2026, 11).plus(14), Month(2028, 1));
    expect(Month(2026, 2).plus(-14), Month(2024, 12));
  });

  test('primeiro e último dia, inclusive fevereiro bissexto', () {
    expect(Month(2026, 4).firstDay, DateTime(2026, 4, 1));
    expect(Month(2026, 4).lastDay, DateTime(2026, 4, 30));
    expect(Month(2028, 2).dayCount, 29);
    expect(Month(2026, 2).dayCount, 28);
  });

  test('fechamento dia 31 em fevereiro cai no último dia do mês', () {
    expect(Month(2026, 2).dayClampedToMonth(31), DateTime(2026, 2, 28));
    expect(Month(2026, 3).dayClampedToMonth(31), DateTime(2026, 3, 31));
  });

  test('distância entre meses', () {
    expect(Month(2026, 10).monthsUntil(Month(2027, 2)), 4);
    expect(Month(2027, 2).monthsUntil(Month(2026, 10)), -4);
  });

  test('ordem, igualdade e pertinência', () {
    expect(Month(2026, 1).isBefore(Month(2026, 2)), isTrue);
    expect([Month(2027, 1), Month(2026, 12)]..sort(), [
      Month(2026, 12),
      Month(2027, 1),
    ]);
    expect(Month.of(DateTime(2026, 12, 13)), Month(2026, 12));
    expect(Month(2026, 12).contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
  });
}
