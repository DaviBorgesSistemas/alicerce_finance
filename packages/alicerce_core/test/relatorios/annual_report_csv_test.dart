import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import 'report_fixtures.dart';

void main() {
  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);

  final report = AnnualReport.build(
    year: 2025,
    currentMonth: Month(2026, 12),
    totals: [
      total(Month(2025, 1), salario, incomeCents: 1000000),
      total(Month(2025, 1), mercado, expenseCents: 250050),
      total(Month(2025, 2), null, expenseCents: 1000),
    ],
    categoriesById: categoriesById,
    incomeByPerson: [
      PersonMonthIncome(
        month: Month(2025, 1),
        personId: ana.id,
        income: const Money.fromCents(1000000),
      ),
    ],
    holders: const [ana],
  );
  final wealth = AnnualWealthReport.build(
    year: 2025,
    snapshots: [
      NetWorthSnapshot(
        month: Month(2025, 12),
        assets: const Money.fromCents(5000000),
        debts: const Money.fromCents(1000000),
      ),
    ],
    investments: [
      Investment(
        id: 'cdb',
        accountId: 'conta-1',
        product: 'CDB 110% CDI',
        assetClass: AssetClass.cdb,
        category: AssetCategory.fixedIncome,
        liquidity: Liquidity.daily,
        goal: InvestmentGoal.unallocated,
        balance: Money.zero,
        balanceUpdatedAt: DateTime.utc(2025, 12, 1),
      ),
    ],
    balanceHistory: [
      InvestmentBalance(
        investmentId: 'cdb',
        date: DateTime(2025, 12, 20),
        balance: const Money.fromCents(300000),
      ),
    ],
    institutionNames: const {'conta-1': 'Inter'},
  );

  late List<String> lines;

  setUp(() {
    final csv = AnnualReportCsv.build(
      report: report,
      wealth: wealth,
      monthLabel: (month) => 'mês $month',
    );
    lines = csv.replaceFirst('\uFEFF', '').split('\r\n');
  });

  test('o arquivo se chama alicerce-relatorio-anual com o ano', () {
    expect(
      AnnualReportCsv.fileName(report),
      'alicerce-relatorio-anual-2025.csv',
    );
  });

  test('o resumo traz entradas, saídas e resultado do ano', () {
    expect(lines.take(4), [
      'Resumo de 2025',
      'Entradas;10000,00',
      'Saídas;2510,50',
      'Resultado;7489,50',
    ]);
  });

  test('cada mês tem uma linha com entradas, saídas e resultado', () {
    expect(lines, contains('mês 2025-01;10000,00;2500,50;7499,50'));
    expect(lines, contains('mês 2025-12;0,00;0,00;0,00'));
  });

  test('as categorias saem com a classificação e o total do ano', () {
    expect(lines, contains('Renda;Salário;10000,00'));
    expect(lines, contains('Despesas obrigatórias;Mercado;2500,50'));
    expect(lines, contains(';Sem categoria;10,00'));
  });

  test('a renda por titular e o patrimônio entram no arquivo', () {
    expect(lines, contains('Ana;10000,00'));
    expect(lines, contains('Ativos;;50000,00'));
    expect(lines, contains('Patrimônio líquido;;40000,00'));
  });

  test('os investimentos mostram o saldo em 31/12 dos dois anos', () {
    expect(lines, contains('Produto;Instituição;31/12/2024;31/12/2025'));
    expect(lines, contains('CDB 110% CDI;Inter;0,00;3000,00'));
  });
}
