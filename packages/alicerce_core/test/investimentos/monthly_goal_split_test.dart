import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const total = Money.fromCents(150000);

  test('o que não foi dividido fica sem destino', () {
    const split = MonthlyGoalSplit(
      total: total,
      shares: {
        InvestmentGoal.emergencyReserve: Money.fromCents(50000),
        InvestmentGoal.shortTermProjects: Money.fromCents(30000),
      },
    );

    expect(split.assigned, const Money.fromCents(80000));
    expect(split.unassigned, const Money.fromCents(70000));
    expect(split.shareOf(InvestmentGoal.emergencyReserve).cents, 50000);
    expect(split.shareOf(InvestmentGoal.longTermProjects), Money.zero);
    expect(split.problem, isNull);
  });

  test('dividir a meta inteira é permitido', () {
    const split = MonthlyGoalSplit(
      total: total,
      shares: {InvestmentGoal.financialIndependence: total},
    );

    expect(split.unassigned, Money.zero);
    expect(split.problem, isNull);
  });

  test('soma maior que a meta não pode ser gravada', () {
    const split = MonthlyGoalSplit(
      total: total,
      shares: {
        InvestmentGoal.emergencyReserve: Money.fromCents(100000),
        InvestmentGoal.longTermProjects: Money.fromCents(60000),
      },
    );

    expect(split.isOverAssigned, isTrue);
    expect(split.unassigned, const Money.fromCents(-10000));
    expect(split.problem, contains('passa da meta mensal'));
  });

  test('"Não alocado" não recebe parte da meta', () {
    const split = MonthlyGoalSplit(
      total: total,
      shares: {InvestmentGoal.unallocated: Money.fromCents(100)},
    );

    expect(split.problem, isNotNull);
    expect(MonthlyGoalSplit.goals, isNot(contains(InvestmentGoal.unallocated)));
    expect(MonthlyGoalSplit.goals, hasLength(5));
  });

  test('sem valores, a divisão está vazia', () {
    expect(const MonthlyGoalSplit(total: total, shares: {}).isEmpty, isTrue);
  });
}
