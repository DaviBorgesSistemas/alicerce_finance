import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

Possession possession(String name, PossessionType type, int cents) =>
    Possession(id: name, type: type, name: name, value: Money.fromCents(cents));

Debt debt(String name, DebtType type, int balanceCents) => Debt(
  id: name,
  type: type,
  name: name,
  institution: '',
  balance: Money.fromCents(balanceCents),
  installment: Money.zero,
);

void main() {
  final netWorth = NetWorth(
    investments: const Money.fromCents(4500000),
    accountsBalance: const Money.fromCents(1200000),
    possessions: [
      possession('Apartamento', PossessionType.realEstate, 30000000),
      possession('Carro', PossessionType.vehicle, 4500000),
      possession('Piano', PossessionType.other, 800000),
    ],
    debts: [
      debt('Financiamento do apartamento', DebtType.financing, 12000000),
      debt('Empréstimo pessoal', DebtType.loan, 500000),
    ],
  );

  test('os ativos somam investimentos, contas e bens', () {
    expect(netWorth.possessionsTotal, const Money.fromCents(35300000));
    expect(netWorth.assets, const Money.fromCents(41000000));
  });

  test('as dívidas se dividem em financiamentos e empréstimos', () {
    expect(netWorth.financingBalance, const Money.fromCents(12000000));
    expect(netWorth.loanBalance, const Money.fromCents(500000));
    expect(netWorth.debtsTotal, const Money.fromCents(12500000));
  });

  test('o patrimônio líquido é ativos menos dívidas', () {
    expect(netWorth.value, const Money.fromCents(28500000));
  });

  test('o patrimônio líquido fica negativo se deve mais do que tem', () {
    final indebted = NetWorth(
      investments: Money.zero,
      accountsBalance: const Money.fromCents(100000),
      possessions: const [],
      debts: [debt('Empréstimo', DebtType.loan, 300000)],
    );

    expect(indebted.value, const Money.fromCents(-200000));
  });

  test('a composição segue a ordem da rosca e traz a parte de cada fatia', () {
    final parts = netWorth.composition();

    expect(
      [for (final part in parts) part.component],
      [
        NetWorthComponent.investments,
        NetWorthComponent.accounts,
        NetWorthComponent.realEstate,
        NetWorthComponent.vehicles,
        NetWorthComponent.otherPossessions,
      ],
    );
    expect(parts.first.amount, const Money.fromCents(4500000));
    expect(parts.first.share, closeTo(4500000 / 41000000, 0.0000001));
    expect(
      parts.map((part) => part.share).reduce((a, b) => a + b),
      closeTo(1, 0.0000001),
    );
  });

  test('a composição deixa de fora o que está zerado', () {
    final onlyAccounts = NetWorth(
      investments: Money.zero,
      accountsBalance: const Money.fromCents(100000),
      possessions: const [],
      debts: const [],
    );

    expect(
      onlyAccounts.composition().single.component,
      NetWorthComponent.accounts,
    );
    expect(onlyAccounts.composition().single.share, 1);
  });

  test('sem ativos, as proporções são zero e não há divisão por zero', () {
    final empty = NetWorth(
      investments: Money.zero,
      accountsBalance: Money.zero,
      possessions: const [],
      debts: [debt('Empréstimo', DebtType.loan, 300000)],
    );

    expect(empty.hasNoAssets, isTrue);
    expect(empty.debtShareOfAssets, 0);
    expect(empty.incomeGeneratingShare, 0);
    expect(empty.composition(), isEmpty);
  });

  test('dívida com saldo zero é apontada como sem saldo informado', () {
    final withMissing = NetWorth(
      investments: Money.zero,
      accountsBalance: Money.zero,
      possessions: const [],
      debts: [
        debt('Carro', DebtType.financing, 0),
        debt('Empréstimo', DebtType.loan, 300000),
      ],
    );

    expect(withMissing.debtsMissingBalance.map((d) => d.name), ['Carro']);
  });

  test('a fotografia do mês guarda ativos e dívidas', () {
    final snapshot = netWorth.snapshotFor(Month(2026, 12));

    expect(snapshot.assets, const Money.fromCents(41000000));
    expect(snapshot.debts, const Money.fromCents(12500000));
    expect(snapshot.net, netWorth.value);
  });

  test('ativos negativos viram zero na fotografia', () {
    final overdrawn = NetWorth(
      investments: Money.zero,
      accountsBalance: const Money.fromCents(-50000),
      possessions: const [],
      debts: const [],
    );

    expect(overdrawn.snapshotFor(Month(2026, 12)).assets, Money.zero);
  });

  group('evolução', () {
    NetWorthSnapshot snapshot(int month, int assetsCents) => NetWorthSnapshot(
      month: Month(2026, month),
      assets: Money.fromCents(assetsCents),
      debts: Money.zero,
    );

    test('traz só os meses da janela, do mais antigo ao mais novo', () {
      final evolution = netWorthEvolution(
        [
          snapshot(12, 300),
          snapshot(3, 100),
          snapshot(9, 200),
          snapshot(7, 150),
        ],
        through: Month(2026, 12),
        months: 6,
      );

      expect([for (final point in evolution) point.month.month], [7, 9, 12]);
    });

    test('mês sem fotografia fica de fora, sem estimativa', () {
      final evolution = netWorthEvolution(
        [snapshot(10, 100), snapshot(12, 300)],
        through: Month(2026, 12),
        months: 12,
      );

      expect(evolution, hasLength(2));
    });
  });
}
