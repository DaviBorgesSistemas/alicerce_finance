import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  Investment investment(
    String product, {
    required int balanceCents,
    String accountId = 'nubank',
    AssetClass assetClass = AssetClass.cdb,
    InvestmentGoal goal = InvestmentGoal.unallocated,
    Liquidity liquidity = Liquidity.daily,
  }) => Investment(
    id: product,
    accountId: accountId,
    product: product,
    assetClass: assetClass,
    category: AssetCategory.values.first,
    liquidity: liquidity,
    goal: goal,
    balance: Money.fromCents(balanceCents),
    balanceUpdatedAt: DateTime(2026, 12, 1),
  );

  String institutionNameOf(String accountId) => switch (accountId) {
    'nubank' => 'Nubank',
    'xp' => 'XP Investimentos',
    _ => '',
  };

  final investments = [
    investment('CDB Liquidez', balanceCents: 500000),
    investment(
      'Tesouro Selic 2031',
      balanceCents: 1200000,
      accountId: 'xp',
      assetClass: AssetClass.treasuryBond,
      goal: InvestmentGoal.emergencyReserve,
    ),
    investment(
      'Ações Brasil',
      balanceCents: 300000,
      accountId: 'xp',
      assetClass: AssetClass.stocks,
      liquidity: Liquidity.nextBusinessDay,
    ),
  ];

  List<String> products(PortfolioQuery query) => [
    for (final item in query.apply(
      investments,
      institutionNameOf: institutionNameOf,
    ))
      item.product,
  ];

  test('sem pedido nenhum, o maior saldo vem primeiro', () {
    expect(products(const PortfolioQuery()), [
      'Tesouro Selic 2031',
      'CDB Liquidez',
      'Ações Brasil',
    ]);
  });

  test('o texto procura no produto sem diferenciar acento nem maiúsculas', () {
    expect(products(const PortfolioQuery(searchText: 'ACOES')), [
      'Ações Brasil',
    ]);
  });

  test('o texto também procura no nome da instituição', () {
    expect(products(const PortfolioQuery(searchText: 'xp')), [
      'Tesouro Selic 2031',
      'Ações Brasil',
    ]);
  });

  test('classe e objetivo filtram juntos', () {
    const query = PortfolioQuery(
      assetClass: AssetClass.treasuryBond,
      goal: InvestmentGoal.emergencyReserve,
    );

    expect(products(query), ['Tesouro Selic 2031']);
    expect(
      products(
        const PortfolioQuery(goal: InvestmentGoal.financialIndependence),
      ),
      isEmpty,
    );
  });

  test('clicar na coluna ordena de A a Z e clicar de novo inverte', () {
    final byProduct = const PortfolioQuery().sortedBy(
      PortfolioSortColumn.product,
    );

    expect(products(byProduct), [
      'Ações Brasil',
      'CDB Liquidez',
      'Tesouro Selic 2031',
    ]);
    expect(products(byProduct.sortedBy(PortfolioSortColumn.product)), [
      'Tesouro Selic 2031',
      'CDB Liquidez',
      'Ações Brasil',
    ]);
  });

  test('o saldo começa do maior para o menor ao trocar de coluna', () {
    final byProduct = const PortfolioQuery().sortedBy(
      PortfolioSortColumn.product,
    );

    final byBalance = byProduct.sortedBy(PortfolioSortColumn.balance);

    expect(byBalance.isAscending, isFalse);
    expect(products(byBalance).first, 'Tesouro Selic 2031');
  });

  test('só a ordem não conta como filtro', () {
    expect(
      const PortfolioQuery().sortedBy(PortfolioSortColumn.product).hasFilter,
      isFalse,
    );
    expect(const PortfolioQuery(searchText: ' x ').hasFilter, isTrue);
    expect(const PortfolioQuery(searchText: '   ').hasFilter, isFalse);
  });
}
