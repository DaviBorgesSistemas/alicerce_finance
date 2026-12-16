import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

Investment investment(String id, String product) => Investment(
  id: id,
  accountId: 'conta-1',
  product: product,
  assetClass: AssetClass.cdb,
  category: AssetCategory.fixedIncome,
  liquidity: Liquidity.daily,
  goal: InvestmentGoal.unallocated,
  balance: Money.zero,
  balanceUpdatedAt: DateTime.utc(2026, 12, 1),
);

InvestmentBalance balance(String id, DateTime date, int cents) =>
    InvestmentBalance(
      investmentId: id,
      date: date,
      balance: Money.fromCents(cents),
    );

NetWorthSnapshot snapshot(Month month, int assetsCents, int debtsCents) =>
    NetWorthSnapshot(
      month: month,
      assets: Money.fromCents(assetsCents),
      debts: Money.fromCents(debtsCents),
    );

void main() {
  AnnualWealthReport build({
    int year = 2026,
    List<NetWorthSnapshot> snapshots = const [],
    List<Investment>? investments,
    List<InvestmentBalance> history = const [],
  }) => AnnualWealthReport.build(
    year: year,
    snapshots: snapshots,
    investments: investments ?? [investment('cdb', 'CDB 110% CDI')],
    balanceHistory: history,
    institutionNames: const {'conta-1': 'Inter'},
  );

  test('o patrimônio do ano é a última fotografia dele', () {
    final report = build(
      snapshots: [
        snapshot(Month(2025, 11), 100, 10),
        snapshot(Month(2025, 12), 120, 10),
        snapshot(Month(2026, 6), 200, 50),
        snapshot(Month(2026, 10), 250, 40),
      ],
    );

    expect(report.netWorth?.month, Month(2026, 10));
    expect(report.netWorth?.net, const Money.fromCents(210));
    expect(report.previousNetWorth?.month, Month(2025, 12));
  });

  test('sem fotografia no ano, o patrimônio é nulo', () {
    final report = build(snapshots: [snapshot(Month(2025, 12), 120, 10)]);

    expect(report.netWorth, isNull);
    expect(report.previousNetWorth, isNotNull);
  });

  test('cada investimento vale o último saldo até 31/12 de cada ano', () {
    final report = build(
      history: [
        balance('cdb', DateTime(2025, 3, 1), 800000),
        balance('cdb', DateTime(2025, 12, 31), 900000),
        balance('cdb', DateTime(2026, 2, 1), 950000),
        balance('cdb', DateTime(2026, 12, 15), 1100000),
      ],
    );

    final position = report.investments.single;
    expect(position.previousBalance, const Money.fromCents(900000));
    expect(position.balance, const Money.fromCents(1100000));
    expect(position.change, const Money.fromCents(200000));
    expect(position.institutionName, 'Inter');
  });

  test('saldo do ano seguinte não entra no ano do relatório', () {
    final report = build(
      year: 2025,
      history: [
        balance('cdb', DateTime(2025, 6, 1), 500000),
        balance('cdb', DateTime(2026, 1, 1), 900000),
      ],
    );

    final position = report.investments.single;
    expect(position.balance, const Money.fromCents(500000));
    expect(position.previousBalance, Money.zero);
  });

  test('ativo aberto no ano começa com saldo zero no ano anterior', () {
    final report = build(
      history: [balance('cdb', DateTime(2026, 5, 1), 300000)],
    );

    expect(report.investments.single.previousBalance, Money.zero);
  });

  test('ativo sem saldo nas duas datas não aparece', () {
    final report = build(
      investments: [investment('cdb', 'CDB'), investment('lci', 'LCI')],
      history: [
        balance('cdb', DateTime(2026, 5, 1), 300000),
        balance('lci', DateTime(2026, 5, 1), 0),
      ],
    );

    expect(report.investments.map((row) => row.investment.id), ['cdb']);
  });

  test('os investimentos vêm do maior saldo para o menor e somam', () {
    final report = build(
      investments: [investment('a', 'Tesouro'), investment('b', 'CDB')],
      history: [
        balance('a', DateTime(2025, 12, 1), 100),
        balance('a', DateTime(2026, 12, 1), 200),
        balance('b', DateTime(2025, 12, 1), 300),
        balance('b', DateTime(2026, 12, 1), 700),
      ],
    );

    expect(report.investments.map((row) => row.investment.id), ['b', 'a']);
    expect(report.investmentsBalance, const Money.fromCents(900));
    expect(report.previousInvestmentsBalance, const Money.fromCents(400));
  });

  test('sem fotografia e sem investimentos, não há o que mostrar', () {
    expect(build(investments: const []).isEmpty, isTrue);
  });
}
