import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/patrimonio/patrimonio_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../contas/fake_repositories.dart';
import '../investimentos/fake_investment_repository.dart';
import 'fake_patrimonio_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);

  final xp = Account(
    id: 'xp',
    institution: 'XP',
    type: AccountType.investment,
    colorHex: '#111111',
    initials: 'XP',
    balance: Money.zero,
  );
  final nubank = Account(
    id: 'nu',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(500000),
  );

  Investment tesouro(int cents) => Investment(
    id: 'tesouro',
    accountId: xp.id,
    product: 'Tesouro Selic 2031',
    assetClass: AssetClass.treasuryBond,
    category: AssetCategory.fixedIncome,
    liquidity: Liquidity.daily,
    goal: InvestmentGoal.unallocated,
    balance: Money.fromCents(cents),
    balanceUpdatedAt: DateTime(2026, 12, 10),
  );

  const apartamento = Possession(
    id: 'apto',
    type: PossessionType.realEstate,
    name: 'Apartamento',
    value: Money.fromCents(30000000),
  );
  const carro = Possession(
    id: 'carro',
    type: PossessionType.vehicle,
    name: 'Carro',
    value: Money.fromCents(4500000),
    ownerPersonId: 'p-ana',
  );
  const financiamento = Debt(
    id: 'fin',
    type: DebtType.financing,
    name: 'Financiamento do apartamento',
    institution: 'Caixa',
    balance: Money.fromCents(12000000),
    installment: Money.fromCents(250000),
    remainingInstallments: 120,
    dueDay: 10,
  );
  const emprestimo = Debt(
    id: 'emp',
    type: DebtType.loan,
    name: 'Empréstimo pessoal',
    institution: '',
    balance: Money.fromCents(500000),
    installment: Money.zero,
  );

  NetWorthSnapshot snapshot(int month, int assetsCents, int debtsCents) =>
      NetWorthSnapshot(
        month: Month(2026, month),
        assets: Money.fromCents(assetsCents),
        debts: Money.fromCents(debtsCents),
      );

  Future<void> pumpPage(
    WidgetTester tester, {
    FakePossessionRepository? possessions,
    FakeDebtRepository? debts,
    FakeNetWorthSnapshotRepository? snapshots,
    List<Investment> investments = const [],
    List<Account>? accounts,
  }) async {
    tester.view.physicalSize = const Size(1440, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          possessionRepositoryProvider.overrideWithValue(
            possessions ?? FakePossessionRepository(),
          ),
          debtRepositoryProvider.overrideWithValue(
            debts ?? FakeDebtRepository(),
          ),
          netWorthSnapshotRepositoryProvider.overrideWithValue(
            snapshots ?? FakeNetWorthSnapshotRepository(),
          ),
          investmentRepositoryProvider.overrideWithValue(
            FakeInvestmentRepository(investments),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(accounts ?? [xp, nubank]),
          ),
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana]),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: PatrimonioPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem bens nem dívidas, explica e oferece o cadastro', (
    tester,
  ) async {
    await pumpPage(tester, accounts: const []);

    expect(find.textContaining('Nenhum bem cadastrado'), findsOneWidget);
    expect(
      find.textContaining('Nenhum financiamento ou dívida'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Nenhum investimento cadastrado'),
      findsOneWidget,
    );
    expect(find.text('Adicionar bem'), findsWidgets);
    expect(find.text('Adicionar dívida'), findsWidgets);
    // A tela grava a fotografia de hoje; um mês só ainda não faz gráfico.
    expect(
      find.textContaining('aparece quando houver dois meses registrados'),
      findsOneWidget,
    );
  });

  testWidgets('com dados, mostra os cartões e o patrimônio líquido', (
    tester,
  ) async {
    await pumpPage(
      tester,
      possessions: FakePossessionRepository([apartamento, carro]),
      debts: FakeDebtRepository([financiamento, emprestimo]),
      investments: [tesouro(4500000)],
    );

    // Ativos: R$ 45.000 + R$ 5.000 + R$ 345.000 = R$ 395.000; dívidas R$ 125.000.
    expect(find.bySemanticsLabel(r'R$ 395.000,00'), findsOneWidget);
    expect(find.bySemanticsLabel(r'R$ 120.000,00'), findsWidgets);
    expect(find.bySemanticsLabel(r'R$ 5.000,00'), findsWidgets);
    expect(find.bySemanticsLabel(r'R$ 270.000,00'), findsOneWidget);
    expect(find.text('Ativos menos dívidas'), findsOneWidget);
    expect(find.text('Apartamento'), findsOneWidget);
    expect(find.text('Veículo · Ana'), findsOneWidget);
    expect(find.text('Imóvel · Família'), findsOneWidget);
    expect(
      find.textContaining('parcela R\$ 2.500,00 todo dia 10 · 120 restantes'),
      findsOneWidget,
    );
  });

  testWidgets('deve mais do que tem: mostra o sinal e a frase, não só a cor', (
    tester,
  ) async {
    await pumpPage(
      tester,
      debts: FakeDebtRepository([financiamento]),
      accounts: [nubank],
    );

    expect(find.bySemanticsLabel(r'-R$ 115.000,00'), findsOneWidget);
    expect(find.textContaining('Deve mais do que tem'), findsOneWidget);
  });

  testWidgets('a composição lista cada parte com valor e percentual', (
    tester,
  ) async {
    await pumpPage(
      tester,
      possessions: FakePossessionRepository([apartamento]),
      investments: [tesouro(10000000)],
      accounts: [xp],
    );

    expect(find.text('Investimentos'), findsOneWidget);
    expect(find.text('Imóveis'), findsOneWidget);
    expect(find.text('25,0%'), findsOneWidget);
    expect(find.text('75,0%'), findsOneWidget);
  });

  testWidgets('dívida sem saldo devedor ganha o aviso com a ação de editar', (
    tester,
  ) async {
    await pumpPage(
      tester,
      debts: FakeDebtRepository([
        const Debt(
          id: 'x',
          type: DebtType.loan,
          name: 'Cheque especial',
          institution: '',
          balance: Money.zero,
          installment: Money.zero,
        ),
      ]),
    );

    expect(
      find.textContaining('Informe o saldo devedor de Cheque especial'),
      findsOneWidget,
    );

    await tester.tap(find.text('Informar saldo'));
    await tester.pumpAndSettle();

    expect(find.text('Editar dívida'), findsOneWidget);
  });

  testWidgets('cadastra um bem pelo painel', (tester) async {
    final possessions = FakePossessionRepository();
    await pumpPage(tester, possessions: possessions);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Adicionar bem'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descrição'),
      'Apartamento',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor estimado'),
      '300000,00',
    );
    await tester.tap(find.text('Salvar bem'));
    await tester.pumpAndSettle();

    final saved = possessions.possessions.single;
    expect(saved.name, 'Apartamento');
    expect(saved.type, PossessionType.realEstate);
    expect(saved.value, const Money.fromCents(30000000));
    expect(saved.ownerPersonId, isNull);
    expect(find.text('Novo bem'), findsNothing);
  });

  testWidgets('bem sem descrição não salva e mostra o problema no campo', (
    tester,
  ) async {
    final possessions = FakePossessionRepository();
    await pumpPage(tester, possessions: possessions);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Adicionar bem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar bem'));
    await tester.pumpAndSettle();

    expect(find.text('Descreva o bem.'), findsOneWidget);
    expect(possessions.possessions, isEmpty);
  });

  testWidgets('cadastra uma dívida com parcela e dia de vencimento', (
    tester,
  ) async {
    final debts = FakeDebtRepository();
    await pumpPage(tester, debts: debts);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Adicionar dívida'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descrição'),
      'Financiamento do carro',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Instituição ou credor'),
      'Banco do Brasil',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Saldo devedor'),
      '35000,00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Parcela mensal'),
      '890,00',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Parcelas restantes'),
      '36',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia de vencimento'),
      '10',
    );
    expect(find.text('Aparece na Agenda'), findsOneWidget);
    await tester.tap(find.text('Salvar dívida'));
    await tester.pumpAndSettle();

    final saved = debts.debts.single;
    expect(saved.name, 'Financiamento do carro');
    expect(saved.institution, 'Banco do Brasil');
    expect(saved.balance, const Money.fromCents(3500000));
    expect(saved.installment, const Money.fromCents(89000));
    expect(saved.remainingInstallments, 36);
    expect(saved.dueDay, 10);
  });

  testWidgets('dia de vencimento fora de 1 a 31 não salva', (tester) async {
    final debts = FakeDebtRepository();
    await pumpPage(tester, debts: debts);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Adicionar dívida'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descrição'),
      'Empréstimo',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia de vencimento'),
      '45',
    );
    await tester.tap(find.text('Salvar dívida'));
    await tester.pumpAndSettle();

    expect(find.text('Informe um dia de 1 a 31.'), findsOneWidget);
    expect(debts.debts, isEmpty);
  });

  testWidgets('excluir um bem oferece Desfazer e desfazer traz de volta', (
    tester,
  ) async {
    final possessions = FakePossessionRepository([carro]);
    await pumpPage(tester, possessions: possessions);

    await tester.tap(find.byTooltip('Editar Carro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(possessions.possessions, isEmpty);
    expect(find.text('Carro excluído.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(possessions.possessions.single.name, 'Carro');
  });

  testWidgets('excluir uma dívida oferece Desfazer', (tester) async {
    final debts = FakeDebtRepository([emprestimo]);
    await pumpPage(tester, debts: debts);

    await tester.tap(find.byTooltip('Editar Empréstimo pessoal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(debts.debts, isEmpty);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(debts.debts.single.name, 'Empréstimo pessoal');
  });

  testWidgets('a tela grava a fotografia do mês com o patrimônio de hoje', (
    tester,
  ) async {
    final snapshots = FakeNetWorthSnapshotRepository();
    await pumpPage(
      tester,
      snapshots: snapshots,
      possessions: FakePossessionRepository([apartamento]),
      debts: FakeDebtRepository([financiamento]),
      accounts: [nubank],
    );

    expect(snapshots.recorded.last, snapshot(12, 30500000, 12000000));
  });

  group('evolução', () {
    testWidgets('com dois meses, mostra a variação e o resumo em texto', (
      tester,
    ) async {
      await pumpPage(
        tester,
        snapshots: FakeNetWorthSnapshotRepository([
          snapshot(10, 20000000, 12000000),
          snapshot(12, 30500000, 12000000),
        ]),
        possessions: FakePossessionRepository([apartamento]),
        debts: FakeDebtRepository([financiamento]),
        accounts: [nubank],
      );

      // Patrimônio de R$ 80.000 em outubro para R$ 185.000 em dezembro.
      expect(
        find.textContaining(r'+R$ 105.000,00 (131%) em 2 meses'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('o patrimônio líquido subiu')),
        findsOneWidget,
      );
    });

    testWidgets('trocar o período tira os meses fora da janela', (
      tester,
    ) async {
      await pumpPage(
        tester,
        snapshots: FakeNetWorthSnapshotRepository([
          snapshot(1, 1000000, 0),
          snapshot(11, 2000000, 0),
          snapshot(12, 3000000, 0),
        ]),
        possessions: FakePossessionRepository([
          Possession(
            id: 'b',
            type: PossessionType.other,
            name: 'Bem',
            value: const Money.fromCents(3000000),
          ),
        ]),
        accounts: const [],
      );

      // Em 6 meses, só novembro e dezembro: a variação é de 1 mês.
      expect(find.textContaining('em 1 mês'), findsOneWidget);

      await tester.tap(find.text('12m'));
      await tester.pumpAndSettle();

      expect(find.textContaining('em 11 meses'), findsOneWidget);
    });

    testWidgets('com um mês só, diz que o gráfico aparece com dois', (
      tester,
    ) async {
      await pumpPage(
        tester,
        snapshots: FakeNetWorthSnapshotRepository([snapshot(12, 3000000, 0)]),
        possessions: FakePossessionRepository([
          Possession(
            id: 'b',
            type: PossessionType.other,
            name: 'Bem',
            value: const Money.fromCents(3000000),
          ),
        ]),
        accounts: const [],
      );

      expect(
        find.textContaining('aparece quando houver dois meses registrados'),
        findsOneWidget,
      );
    });
  });

  testWidgets('erro ao carregar os bens oferece tentar de novo', (
    tester,
  ) async {
    await pumpPage(
      tester,
      possessions: FakePossessionRepository()..shouldFail = true,
    );

    expect(
      find.textContaining('Não foi possível carregar os bens'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsWidgets);
  });
}
