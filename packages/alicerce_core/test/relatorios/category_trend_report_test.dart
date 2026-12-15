import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'report_fixtures.dart';

void main() {
  final september = Month(2026, 9);
  final october = Month(2026, 10);
  final november = Month(2026, 11);
  final december = Month(2026, 12);
  final months = [september, october, november, december];

  CategoryTrendReport build(
    List<CategoryMonthTotal> totals, {
    TrendSide side = TrendSide.expenses,
    TrendSort sort = TrendSort.total,
    List<Month>? reportMonths,
  }) => CategoryTrendReport.build(
    side: side,
    months: reportMonths ?? months,
    totals: totals,
    categoriesById: categoriesById,
    sort: sort,
  );

  List<String> namesOf(CategoryTrendReport report) => [
    for (final row in report.rows) row.category.name,
  ];

  test('saídas trazem gastos e investimentos, com estornos descontados', () {
    final report = build([
      total(september, mercado, expenseCents: 120000, incomeCents: 2000),
      total(september, tesouro, expenseCents: 50000),
      total(september, salario, incomeCents: 1000000),
      total(september, resgate, expenseCents: 30000),
      total(september, null, expenseCents: 9000),
    ]);

    expect(namesOf(report), ['Mercado', 'Tesouro Direto']);
    expect(report.rows.first.amounts.first, const Money.fromCents(118000));
  });

  test('entradas trazem só as categorias de renda', () {
    final report = build(side: TrendSide.income, [
      total(september, salario, incomeCents: 1000000, expenseCents: 10000),
      total(september, mercado, expenseCents: 120000),
    ]);

    expect(namesOf(report), ['Salário']);
    expect(report.rows.single.amounts.first, const Money.fromCents(990000));
  });

  test('cada mês tem a sua coluna, com zero onde não houve lançamento', () {
    final report = build([
      total(september, agua, expenseCents: 9000),
      total(november, agua, expenseCents: 11000),
    ]);

    expect(report.rows.single.amounts, const [
      Money.fromCents(9000),
      Money.zero,
      Money.fromCents(11000),
      Money.zero,
    ]);
  });

  test('a média divide pelos meses fechados, sem o mês atual', () {
    final report = build([
      total(september, mercado, expenseCents: 100000),
      total(october, mercado, expenseCents: 100000),
      total(november, mercado, expenseCents: 100001),
      total(december, mercado, expenseCents: 20000),
    ]);

    expect(report.rows.single.average, const Money.fromCents(100000));
    expect(report.averageTotal, const Money.fromCents(100000));
  });

  test('a parte no total usa os meses fechados', () {
    final report = build([
      total(september, mercado, expenseCents: 75000),
      total(september, agua, expenseCents: 25000),
      total(december, agua, expenseCents: 900000),
    ]);

    final shares = {
      for (final row in report.rows) row.category.name: row.share,
    };
    expect(shares, {'Mercado': 0.75, 'Água': 0.25});
  });

  group('variação do último mês fechado', () {
    test('compara novembro com a média de setembro e outubro', () {
      final report = build([
        total(september, mercado, expenseCents: 100000),
        total(october, mercado, expenseCents: 140000),
        total(november, mercado, expenseCents: 150000),
      ]);

      // 150.000 contra a média de 120.000: 25% a mais.
      expect(report.rows.single.change, closeTo(0.25, 0.0001));
    });

    test('queda aparece negativa', () {
      final report = build(
        reportMonths: [october, november, december],
        [
          total(october, mercado, expenseCents: 100000),
          total(november, mercado, expenseCents: 80000),
        ],
      );

      expect(report.rows.single.change, closeTo(-0.2, 0.0001));
    });

    test('mês fechado sem gasto entra na média anterior', () {
      final report = build([
        total(october, mercado, expenseCents: 100000),
        total(november, mercado, expenseCents: 80000),
      ]);

      // 80.000 contra a média de setembro (zero) e outubro: 60% a mais.
      expect(report.rows.single.change, closeTo(0.6, 0.0001));
    });

    test('sem gasto nos meses anteriores, não há comparação', () {
      final report = build([total(november, mercado, expenseCents: 80000)]);

      expect(report.rows.single.change, isNull);
    });

    test('com um mês fechado só, não há comparação', () {
      final report = build(
        reportMonths: [november, december],
        [total(november, mercado, expenseCents: 80000)],
      );

      expect(report.rows.single.change, isNull);
    });
  });

  test('categoria só com estornos no período fica de fora', () {
    final report = build([total(september, mercado, incomeCents: 5000)]);

    expect(report.isEmpty, isTrue);
  });

  test('o rodapé soma cada mês', () {
    final report = build([
      total(september, mercado, expenseCents: 100000),
      total(september, agua, expenseCents: 9000),
      total(december, agua, expenseCents: 11000),
    ]);

    expect(report.monthTotals, const [
      Money.fromCents(109000),
      Money.zero,
      Money.zero,
      Money.fromCents(11000),
    ]);
  });

  group('ordem', () {
    final totals = [
      total(october, agua, expenseCents: 10000),
      total(november, agua, expenseCents: 20000),
      total(october, mercado, expenseCents: 100000),
      total(november, mercado, expenseCents: 90000),
      total(november, casa, expenseCents: 50000),
    ];

    test('pelo maior total nos meses fechados', () {
      expect(namesOf(build(totals)), ['Mercado', 'Casa', 'Água']);
    });

    test('pela maior alta, com as sem comparação no fim', () {
      expect(namesOf(build(totals, sort: TrendSort.change)), [
        'Água',
        'Mercado',
        'Casa',
      ]);
    });

    test('pelo nome, sem diferenciar acentos', () {
      expect(namesOf(build(totals, sort: TrendSort.name)), [
        'Água',
        'Casa',
        'Mercado',
      ]);
    });

    test('reordenar mantém os números', () {
      final report = build(totals).sortedBy(TrendSort.name);

      expect(namesOf(report), ['Água', 'Casa', 'Mercado']);
      expect(report.monthTotals[2], const Money.fromCents(160000));
    });
  });
}
