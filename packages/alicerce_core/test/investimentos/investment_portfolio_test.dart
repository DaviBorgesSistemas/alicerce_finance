import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

Investment investment(
  String product,
  int cents, {
  AssetClass assetClass = AssetClass.cdb,
  AssetCategory category = AssetCategory.fixedIncome,
  InvestmentGoal goal = InvestmentGoal.unallocated,
}) => Investment(
  id: product,
  accountId: 'conta-1',
  product: product,
  assetClass: assetClass,
  category: category,
  liquidity: Liquidity.daily,
  goal: goal,
  balance: Money.fromCents(cents),
  balanceUpdatedAt: DateTime.utc(2026, 12, 1),
);

void main() {
  final portfolio = InvestmentPortfolio([
    investment(
      'Tesouro Selic 2031',
      3000000,
      assetClass: AssetClass.treasuryBond,
      goal: InvestmentGoal.emergencyReserve,
    ),
    investment('CDB 110% CDI', 1000000, goal: InvestmentGoal.emergencyReserve),
    investment(
      'FII XPML11',
      500000,
      assetClass: AssetClass.realEstateFund,
      category: AssetCategory.variableIncome,
    ),
  ]);

  test('o total soma o saldo de todos os ativos', () {
    expect(portfolio.total, const Money.fromCents(4500000));
  });

  test('soma o que está alocado em cada objetivo', () {
    expect(
      portfolio.allocatedTo(InvestmentGoal.emergencyReserve),
      const Money.fromCents(4000000),
    );
    expect(portfolio.unallocated, const Money.fromCents(500000));
  });

  test('lista os ativos do maior para o menor saldo', () {
    expect(portfolio.byBalance.map((item) => item.product), [
      'Tesouro Selic 2031',
      'CDB 110% CDI',
      'FII XPML11',
    ]);
  });

  test('divide a carteira por categoria com a parte de cada uma', () {
    final slices = portfolio.byCategory();

    expect(slices.map((slice) => slice.label), [
      'Renda fixa',
      'Renda variável',
    ]);
    expect(slices.first.balance, const Money.fromCents(4000000));
    expect(slices.first.share, closeTo(0.8889, 0.0001));
  });

  test('não cria fatia para saldo zerado', () {
    final withEmptyAsset = InvestmentPortfolio([
      investment('CDB antigo', 0),
      investment('Poupança', 100000, assetClass: AssetClass.savings),
    ]);

    expect(withEmptyAsset.byAssetClass().map((slice) => slice.label), [
      'Poupança',
    ]);
  });

  test('passando de sete fatias, as menores se juntam em Outros', () {
    final tenClasses = InvestmentPortfolio([
      for (final (index, assetClass) in AssetClass.values.indexed)
        investment(
          'Ativo $index',
          (100 - index) * 10000,
          assetClass: assetClass,
        ),
    ]);

    final slices = tenClasses.byAssetClass();

    expect(slices, hasLength(InvestmentPortfolio.maxSlices));
    expect(slices.last.label, 'Outros');
    expect(Money.sum(slices.map((slice) => slice.balance)), tenClasses.total);
  });

  test('carteira vazia não tem fatias nem total', () {
    final empty = InvestmentPortfolio(const []);

    expect(empty.isEmpty, isTrue);
    expect(empty.total, Money.zero);
    expect(empty.byGoal(), isEmpty);
  });
}
