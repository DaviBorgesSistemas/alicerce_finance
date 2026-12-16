import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'report_fixtures.dart';

void main() {
  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );

  AnnualReport build(
    List<CategoryMonthTotal> totals, {
    int year = 2025,
    Month? currentMonth,
    List<PersonMonthIncome> incomes = const [],
  }) => AnnualReport.build(
    year: year,
    currentMonth: currentMonth ?? Month(2026, 12),
    totals: totals,
    categoriesById: categoriesById,
    incomeByPerson: incomes,
    holders: [ana, davi, elisa],
  );

  PersonMonthIncome income(Month month, Person? person, int cents) =>
      PersonMonthIncome(
        month: month,
        personId: person?.id,
        income: Money.fromCents(cents),
      );

  test('um ano fechado tem os 12 meses, de janeiro a dezembro', () {
    final report = build([total(Month(2025, 3), mercado, expenseCents: 50000)]);

    expect(report.months, hasLength(12));
    expect(report.months.first.month, Month(2025, 1));
    expect(report.months.last.month, Month(2025, 12));
    expect(report.isInProgress, isFalse);
    expect(report.months.any((month) => month.isInProgress), isFalse);
  });

  test('o ano atual vai de janeiro ao mês de hoje, que fica em andamento', () {
    final report = build(
      [total(Month(2026, 2), mercado, expenseCents: 50000)],
      year: 2026,
      currentMonth: Month(2026, 4),
    );

    expect(report.months.map((month) => month.month.month), [1, 2, 3, 4]);
    expect(report.isInProgress, isTrue);
    expect(report.months.last.isInProgress, isTrue);
  });

  test(
    'entradas, saídas e resultado somam o ano sem a classificação neutra',
    () {
      final report = build([
        total(Month(2025, 1), salario, incomeCents: 1000000),
        total(Month(2025, 2), salario, incomeCents: 1000000),
        total(Month(2025, 1), mercado, expenseCents: 300000),
        total(Month(2025, 2), mercado, expenseCents: 100000),
        total(Month(2025, 2), resgate, incomeCents: 500000),
        total(Month(2024, 12), salario, incomeCents: 999999),
      ]);

      expect(report.income, const Money.fromCents(2000000));
      expect(report.expense, const Money.fromCents(400000));
      expect(report.net, const Money.fromCents(1600000));
      expect(report.savingsRate, closeTo(0.8, 0.0001));
      expect(report.savingsLevel, SavingsLevel.great);
    },
  );

  test('a taxa de poupança é nula sem entradas', () {
    final report = build([total(Month(2025, 1), mercado, expenseCents: 100)]);

    expect(report.savingsRate, isNull);
    expect(report.savingsLevel, isNull);
  });

  test('o total de cada categoria desconta estornos e agrupa por '
      'classificação, da maior para a menor', () {
    final report = build([
      total(Month(2025, 1), mercado, expenseCents: 300000, incomeCents: 20000),
      total(Month(2025, 2), mercado, expenseCents: 100000),
      total(Month(2025, 2), agua, expenseCents: 60000),
      total(Month(2025, 3), tesouro, expenseCents: 700000),
    ]);

    final [investimentosGroup, obrigatoriasGroup] = report.expenseGroups;
    expect(investimentosGroup.group, investimentos);
    expect(investimentosGroup.total, const Money.fromCents(700000));
    expect(obrigatoriasGroup.group, obrigatorias);
    expect(obrigatoriasGroup.total, const Money.fromCents(440000));
    expect(
      [for (final row in obrigatoriasGroup.categories) row.category],
      [mercado, agua],
    );
    expect(
      obrigatoriasGroup.categories.first.total,
      const Money.fromCents(380000),
    );
  });

  test('categoria sem total positivo no ano não aparece', () {
    final report = build([
      total(Month(2025, 1), agua, expenseCents: 5000, incomeCents: 8000),
    ]);

    expect(report.expenseGroups, isEmpty);
  });

  test('entradas por categoria só trazem classificações de entrada', () {
    final report = build([
      total(Month(2025, 1), salario, incomeCents: 1000000),
      total(Month(2025, 1), mercado, expenseCents: 1000),
      total(Month(2025, 1), resgate, incomeCents: 5000),
    ]);

    expect(report.incomeGroups.single.group, renda);
    expect(report.incomeGroups.single.total, const Money.fromCents(1000000));
  });

  test('lançamentos sem categoria ficam numa linha à parte', () {
    final report = build([
      total(Month(2025, 1), null, incomeCents: 7000, expenseCents: 3000),
    ]);

    expect(report.uncategorizedIncome, const Money.fromCents(7000));
    expect(report.uncategorizedExpense, const Money.fromCents(3000));
    expect(report.income, const Money.fromCents(7000));
    expect(report.expense, const Money.fromCents(3000));
  });

  test('a renda por titular soma o ano, só dos titulares, e separa quem '
      'ficou sem titular', () {
    final report = build(
      const [],
      incomes: [
        income(Month(2025, 1), ana, 800000),
        income(Month(2025, 2), ana, 850000),
        income(Month(2025, 2), davi, 300000),
        income(Month(2025, 3), null, 50000),
        income(Month(2024, 12), ana, 999999),
      ],
    );

    final [anaRow, daviRow] = report.holderIncomes;
    expect(anaRow.person, ana);
    expect(anaRow.total, const Money.fromCents(1650000));
    expect(daviRow.total, const Money.fromCents(300000));
    expect(report.unassignedIncome, const Money.fromCents(50000));
    expect(report.holdersIncome, const Money.fromCents(2000000));
    expect(report.incomeShareOf(anaRow.total), closeTo(0.825, 0.0001));
  });

  test('titular sem renda aparece com zero e sem sobra não há linha sem '
      'titular', () {
    final report = build(const []);

    expect(report.holderIncomes.map((row) => row.total.isZero), [true, true]);
    expect(report.unassignedIncome, isNull);
    expect(report.incomeShareOf(Money.zero), isNull);
  });

  test('um ano sem lançamentos está vazio', () {
    expect(build(const []).isEmpty, isTrue);
    expect(
      build([total(Month(2025, 5), mercado, expenseCents: 1)]).isEmpty,
      isFalse,
    );
  });
}
