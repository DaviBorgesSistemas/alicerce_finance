import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('o período mensal é só o próprio mês', () {
    expect(PlanPeriod.monthly.monthsAround(Month(2026, 7)), [Month(2026, 7)]);
  });

  test('o período anual vai de janeiro a dezembro do ano do mês', () {
    final months = PlanPeriod.annual.monthsAround(Month(2026, 7));

    expect(months, hasLength(12));
    expect(months.first, Month(2026, 1));
    expect(months.last, Month(2026, 12));
  });

  test('mensal para anual multiplica por 12', () {
    expect(
      PlanPeriod.annual.fromMonthly(const Money.fromCents(150000)),
      const Money.fromCents(1800000),
    );
  });

  test('anual para mensal divide por 12 e arredonda ao centavo', () {
    expect(
      PlanPeriod.annual.toMonthly(const Money.fromCents(100000)),
      const Money.fromCents(8333),
    );
    expect(
      PlanPeriod.annual.toMonthly(const Money.fromCents(1800000)),
      const Money.fromCents(150000),
    );
    // R$ 0,06 no ano = meio centavo por mês: arredonda para cima.
    expect(
      PlanPeriod.annual.toMonthly(const Money.fromCents(6)),
      const Money.fromCents(1),
    );
  });
}
