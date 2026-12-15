import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'report_fixtures.dart';

void main() {
  final november = Month(2026, 11);
  final december = Month(2026, 12);
  final period = ReportPeriod(
    currentMonth: december,
    range: ReportRange.threeMonths,
  );
  final totals = [
    total(november, salario, incomeCents: 1000000),
    total(november, mercado, expenseCents: 123456),
    total(december, mercado, expenseCents: 10000),
  ];

  String monthLabel(Month month) => month == november ? 'novembro' : 'dezembro';

  CashFlowReport cashFlow() => CashFlowReport.build(
    period: period,
    totals: totals,
    categoriesById: categoriesById,
  );

  CategoryTrendReport trend(TrendSide side) => CategoryTrendReport.build(
    side: side,
    months: [november, december],
    totals: totals,
    categoriesById: categoriesById,
  );

  List<String> linesOf(String csv) =>
      csv.replaceFirst('﻿', '').trimRight().split('\r\n');

  test('traz os quatro blocos separados por linha vazia', () {
    final csv = ReportCsv.build(
      cashFlow: cashFlow(),
      expenses: trend(TrendSide.expenses),
      income: trend(TrendSide.income),
      tags: const [
        TagTotal(
          name: 'Férias',
          income: Money.zero,
          expense: Money.fromCents(250000),
          transactionCount: 3,
        ),
      ],
      monthLabel: monthLabel,
    );

    expect(linesOf(csv), [
      'Fluxo de caixa',
      'Mês;Entradas;Saídas;Resultado',
      'novembro;10000,00;1234,56;8765,44',
      'dezembro (em andamento);0,00;100,00;-100,00',
      '',
      'Saídas por categoria',
      'Categoria;Classificação;novembro;dezembro;Média dos meses fechados',
      'Mercado;Despesas obrigatórias;1234,56;100,00;1234,56',
      '',
      'Entradas por categoria',
      'Categoria;Classificação;novembro;dezembro;Média dos meses fechados',
      'Salário;Renda;10000,00;0,00;10000,00',
      '',
      'Tags',
      'Tag;Lançamentos;Entradas;Saídas',
      'Férias;3;0,00;2500,00',
    ]);
  });

  test('o nome do arquivo diz o período mostrado', () {
    expect(
      ReportCsv.fileName(cashFlow()),
      'alicerce-relatorio-2026-11-a-2026-12.csv',
    );
  });

  test('nome de tag que parece fórmula vira texto', () {
    final csv = ReportCsv.build(
      cashFlow: cashFlow(),
      expenses: trend(TrendSide.expenses),
      income: trend(TrendSide.income),
      tags: const [
        TagTotal(
          name: '=HIPERLINK("x")',
          income: Money.zero,
          expense: Money.fromCents(100),
          transactionCount: 1,
        ),
      ],
      monthLabel: monthLabel,
    );

    expect(linesOf(csv).last, '"\'=HIPERLINK(""x"")";1;0,00;1,00');
  });
}
