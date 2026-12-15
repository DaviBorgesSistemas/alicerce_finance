import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'report_fixtures.dart';

void main() {
  final december = Month(2026, 12);
  final threeMonths = ReportPeriod(
    currentMonth: december,
    range: ReportRange.threeMonths,
  );

  CashFlowReport build(
    List<CategoryMonthTotal> totals, {
    ReportPeriod? period,
  }) => CashFlowReport.build(
    period: period ?? threeMonths,
    totals: totals,
    categoriesById: categoriesById,
  );

  test('o período de 3 meses vai de setembro ao mês atual', () {
    expect(threeMonths.months, [
      Month(2026, 9),
      Month(2026, 10),
      Month(2026, 11),
      december,
    ]);
  });

  test('cada mês soma entradas e saídas sem a classificação neutra', () {
    final report = build([
      total(Month(2026, 9), salario, incomeCents: 1200000),
      total(Month(2026, 9), mercado, expenseCents: 180000, incomeCents: 5000),
      total(Month(2026, 9), resgate, incomeCents: 300000),
    ]);

    final september = report.months.first;
    expect(september.income, const Money.fromCents(1205000));
    expect(september.expense, const Money.fromCents(180000));
    expect(september.net, const Money.fromCents(1025000));
  });

  test('lançamento sem categoria conta pelo sinal', () {
    final report = build([
      total(Month(2026, 9), null, incomeCents: 10000, expenseCents: 4000),
    ]);

    expect(report.months.first.income, const Money.fromCents(10000));
    expect(report.months.first.expense, const Money.fromCents(4000));
  });

  test('o período começa no primeiro mês com lançamentos', () {
    final report = build([
      total(Month(2026, 11), mercado, expenseCents: 50000),
    ]);

    expect(
      [for (final month in report.months) month.month],
      [Month(2026, 11), december],
    );
    expect(report.startsAfterPeriodStart, isTrue);
  });

  test('mês sem lançamentos no meio do período aparece zerado', () {
    final report = build([
      total(Month(2026, 9), mercado, expenseCents: 50000),
      total(Month(2026, 11), mercado, expenseCents: 70000),
    ]);

    final october = report.months[1];
    expect(october.month, Month(2026, 10));
    expect(october.hasMovement, isFalse);
    expect(report.startsAfterPeriodStart, isFalse);
  });

  test('sem lançamentos, o relatório fica vazio e sem indicadores', () {
    final report = build(const []);

    expect(report.isEmpty, isTrue);
    expect(report.averageIncome, isNull);
    expect(report.savingsRate, isNull);
    expect(report.bestMonth, isNull);
  });

  test('o mês atual aparece, marcado em andamento', () {
    final report = build([total(december, mercado, expenseCents: 30000)]);

    expect(report.months.single.isInProgress, isTrue);
  });

  group('indicadores do período (só meses fechados)', () {
    final totals = [
      total(Month(2026, 9), salario, incomeCents: 1000000),
      total(Month(2026, 9), mercado, expenseCents: 800000),
      total(Month(2026, 10), salario, incomeCents: 1000000),
      total(Month(2026, 10), mercado, expenseCents: 700000),
      total(Month(2026, 11), salario, incomeCents: 1100000),
      total(Month(2026, 11), tesouro, expenseCents: 1000000),
      // Dezembro está pela metade e não entra nas médias.
      total(december, mercado, expenseCents: 50000),
    ];

    test('entrada e saída médias dividem pelos meses fechados', () {
      final report = build(totals);

      expect(report.averageIncome, const Money.fromCents(1033333));
      expect(report.averageExpense, const Money.fromCents(833333));
    });

    test('a taxa de poupança é o que sobrou das entradas', () {
      final report = build(totals);

      // (31.000 - 25.000) / 31.000
      expect(report.savingsRate, closeTo(0.1935, 0.0001));
      expect(report.savingsLevel, SavingsLevel.good);
    });

    test('o melhor mês é o fechado de maior resultado', () {
      final report = build(totals);

      expect(report.bestMonth?.month, Month(2026, 10));
    });

    test('meses fechados sem movimento não baixam as médias', () {
      final report = build([
        total(Month(2026, 9), salario, incomeCents: 900000),
        total(Month(2026, 11), salario, incomeCents: 1100000),
      ]);

      expect(report.averageIncome, const Money.fromCents(1000000));
    });

    test('só com o mês atual, ainda não há médias', () {
      final report = build([total(december, salario, incomeCents: 500000)]);

      expect(report.averageIncome, isNull);
      expect(report.bestMonth, isNull);
    });
  });

  group('faixas da taxa de poupança', () {
    test('20% ou mais é ótima', () {
      expect(SavingsLevel.of(0.2), SavingsLevel.great);
    });

    test('de 10% a 20% é boa', () {
      expect(SavingsLevel.of(0.1), SavingsLevel.good);
    });

    test('abaixo de 10% é baixa', () {
      expect(SavingsLevel.of(0), SavingsLevel.low);
    });

    test('negativa quando gastam mais do que entra', () {
      expect(SavingsLevel.of(-0.05), SavingsLevel.negative);
    });
  });

  test('a poupança do mês fica vazia sem entradas', () {
    final report = build([total(Month(2026, 9), mercado, expenseCents: 100)]);

    expect(report.months.first.savingsRate, isNull);
  });
}
