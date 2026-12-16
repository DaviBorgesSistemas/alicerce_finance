import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/contas/contas_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fake_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );
  final today = DateTime(2026, 12, 13);

  final nubankDavi = Account(
    id: 'nu-davi',
    institution: 'Nubank',
    ownerPersonId: davi.id,
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(331839),
    balanceUpdatedAt: DateTime(2026, 12, 10),
  );
  final santanderAna = Account(
    id: 'sant-ana',
    institution: 'Santander',
    ownerPersonId: ana.id,
    type: AccountType.checking,
    colorHex: '#c4161c',
    initials: 'SA',
    balance: const Money.fromCents(12405),
    balanceUpdatedAt: DateTime(2026, 10, 1),
  );
  final nubankPlatinum = CreditCard(
    id: 'card-7772',
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(885000),
    billingDays: const BillingDays(closingDay: 5, dueDay: 12),
    colorHex: '#820ad1',
    ownerPersonId: davi.id,
    paymentAccountId: nubankDavi.id,
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeAccountRepository accounts,
    FakeCreditCardRepository? cards,
    FakeCardStatementRepository? statements,
  }) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository([ana, davi, elisa]),
          ),
          accountRepositoryProvider.overrideWithValue(accounts),
          creditCardRepositoryProvider.overrideWithValue(
            cards ?? FakeCreditCardRepository(),
          ),
          cardStatementRepositoryProvider.overrideWithValue(
            statements ?? FakeCardStatementRepository(),
          ),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: ContasPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem contas nem cartões, explica e oferece o cadastro', (
    tester,
  ) async {
    await pumpPage(tester, accounts: FakeAccountRepository());

    expect(find.textContaining('Nenhuma conta cadastrada'), findsOneWidget);
    expect(find.text('Cadastrar conta'), findsOneWidget);
    expect(find.textContaining('Nenhum cartão cadastrado'), findsOneWidget);
    expect(find.text('Cadastrar cartão'), findsOneWidget);
  });

  testWidgets('lista as contas com total, titular e saldo desatualizado', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi, santanderAna]),
    );

    expect(find.text('Nubank'), findsOneWidget);
    expect(find.text('Santander'), findsOneWidget);
    expect(find.bySemanticsLabel(r'R$ 3.442,44'), findsOneWidget);
    expect(find.text('DAVI'), findsOneWidget);
    expect(find.text('Saldo de 10/12/2026'), findsOneWidget);
    expect(find.text('Saldo de 01/10/2026 · desatualizado'), findsOneWidget);
  });

  testWidgets('cartão mostra a fatura aberta e a conta que paga', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
    );

    expect(find.textContaining('Nubank Platinum'), findsOneWidget);
    expect(find.text('fecha 05/01/2027, vence 12/01/2027'), findsOneWidget);
    expect(find.text('DAVI · fecha dia 5, vence dia 12'), findsOneWidget);
    expect(find.text('Paga com Nubank'), findsOneWidget);
  });

  testWidgets('cartão mostra o valor da fatura aberta e o uso do limite', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
      statements: FakeCardStatementRepository(
        totals: [
          StatementTotals(
            cardId: nubankPlatinum.id,
            month: Month(2027, 1),
            charged: const Money.fromCents(120000),
            paid: Money.zero,
          ),
        ],
      ),
    );

    expect(find.bySemanticsLabel(r'R$ 1.200,00'), findsOneWidget);
    expect(find.text(r'14% em uso · R$ 7.650,00 disponível'), findsOneWidget);
    expect(find.text('Pagar fatura'), findsNothing);
  });

  testWidgets('fatura fechada e vencida aparece como atrasada, com o botão '
      'de pagar', (tester) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
      statements: FakeCardStatementRepository(
        totals: [
          StatementTotals(
            cardId: nubankPlatinum.id,
            month: Month(2026, 12),
            charged: const Money.fromCents(80000),
            paid: const Money.fromCents(30000),
          ),
        ],
      ),
    );

    expect(
      find.text('Fatura de dezembro (atrasada, vence 12/12/2026)'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(r'R$ 500,00'), findsOneWidget);
    expect(find.text('Pagar fatura'), findsOneWidget);
  });

  testWidgets('paga a fatura com a conta do cartão pelo painel', (
    tester,
  ) async {
    final statements = FakeCardStatementRepository(
      totals: [
        StatementTotals(
          cardId: nubankPlatinum.id,
          month: Month(2026, 12),
          charged: const Money.fromCents(80000),
          paid: Money.zero,
        ),
      ],
      statementLines: {
        (nubankPlatinum.id, Month(2026, 12)): [
          Transaction(
            id: 't-1',
            date: DateTime(2026, 12, 2),
            amount: const Money.fromCents(-80000),
            means: CardMeans(nubankPlatinum.id),
            merchant: 'Supermercado Boa Compra',
            statementMonth: Month(2026, 12),
          ),
        ],
      },
    );
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
      statements: statements,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Pagar fatura'));
    await tester.pumpAndSettle();
    expect(find.text('Supermercado Boa Compra'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Pagar fatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Pagar fatura').last);
    await tester.pumpAndSettle();

    final payment = statements.payments.single;
    expect(payment.cardId, nubankPlatinum.id);
    expect(payment.statementMonth, Month(2026, 12));
    expect(payment.accountId, nubankDavi.id);
    expect(payment.amount, const Money.fromCents(80000));
    expect(payment.date, today);
  });

  testWidgets('fatura sem compras explica como as compras entram nela', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
    );

    await tester.tap(find.widgetWithText(TextButton, 'Ver fatura'));
    await tester.pumpAndSettle();

    expect(find.text('Fatura de janeiro de 2027'), findsOneWidget);
    expect(find.textContaining('Nenhuma compra nesta fatura'), findsOneWidget);
  });

  testWidgets('erro ao carregar explica e oferece tentar de novo', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository()..shouldFail = true,
    );

    expect(
      find.textContaining('Não foi possível carregar as contas.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsWidgets);
  });

  testWidgets('cadastra uma conta pelo painel lateral', (tester) async {
    final accounts = FakeAccountRepository();
    await pumpPage(tester, accounts: accounts);

    await tester.tap(find.byTooltip('Nova conta'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Banco ou instituição'),
      'Banco Inter',
    );
    await tester.tap(find.text('Salvar conta'));
    await tester.pumpAndSettle();

    final saved = accounts.accounts.single;
    expect(saved.institution, 'Banco Inter');
    expect(saved.initials, 'BA');
    expect(saved.ownerPersonId, ana.id, reason: 'primeiro titular sugerido');
    expect(find.text('Banco Inter'), findsOneWidget);
  });

  testWidgets('conta sem instituição mostra o erro no campo', (tester) async {
    final accounts = FakeAccountRepository();
    await pumpPage(tester, accounts: accounts);

    await tester.tap(find.byTooltip('Nova conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar conta'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o banco ou a instituição.'), findsOneWidget);
    expect(accounts.accounts, isEmpty);
  });

  testWidgets('cartão com final incompleto mostra o erro no campo', (
    tester,
  ) async {
    final cards = FakeCreditCardRepository();
    await pumpPage(tester, accounts: FakeAccountRepository(), cards: cards);

    await tester.tap(find.byTooltip('Novo cartão'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome do cartão'),
      'Inter Black',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Final'), '12');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia do fechamento'),
      '3',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia do vencimento'),
      '10',
    );
    await tester.tap(find.text('Salvar cartão'));
    await tester.pumpAndSettle();

    expect(find.text('Informe os 4 últimos números.'), findsOneWidget);
    expect(cards.cards, isEmpty);
  });

  testWidgets('a variante do cartão aparece abaixo do nome', (tester) async {
    final gold = CreditCard(
      id: nubankPlatinum.id,
      name: nubankPlatinum.name,
      lastFourDigits: nubankPlatinum.lastFourDigits,
      limit: nubankPlatinum.limit,
      billingDays: nubankPlatinum.billingDays,
      colorHex: nubankPlatinum.colorHex,
      ownerPersonId: davi.id,
      paymentAccountId: nubankDavi.id,
      variant: CreditCardVariant.gold,
    );
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([gold]),
    );

    expect(find.text('Cartão Gold'), findsOneWidget);
  });

  testWidgets('cartão sem variante não mostra a linha da variante', (
    tester,
  ) async {
    await pumpPage(
      tester,
      accounts: FakeAccountRepository([nubankDavi]),
      cards: FakeCreditCardRepository([nubankPlatinum]),
    );

    expect(find.textContaining('Cartão Gold'), findsNothing);
    expect(find.textContaining('Cartão Platinum'), findsNothing);
  });

  testWidgets('escolhe a variante ao cadastrar o cartão', (tester) async {
    final cards = FakeCreditCardRepository();
    await pumpPage(tester, accounts: FakeAccountRepository(), cards: cards);

    await tester.tap(find.byTooltip('Novo cartão'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome do cartão'),
      'Inter',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Final'), '1234');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia do fechamento'),
      '3',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Dia do vencimento'),
      '10',
    );
    await tester.ensureVisible(find.text('Variante do cartão'));
    await tester.tap(find.text('Variante do cartão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Company').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar cartão'));
    await tester.pumpAndSettle();

    expect(cards.cards.single.variant, CreditCardVariant.company);
  });

  testWidgets('excluir conta oferece desfazer', (tester) async {
    final accounts = FakeAccountRepository([nubankDavi]);
    await pumpPage(tester, accounts: accounts);

    await tester.tap(find.byTooltip('Excluir conta'));
    await tester.pumpAndSettle();
    expect(accounts.accounts, isEmpty);
    expect(find.text('Conta Nubank excluída.'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(accounts.accounts.single.id, nubankDavi.id);
  });

  testWidgets('em janela estreita, cartões ficam embaixo das contas', (
    tester,
  ) async {
    await pumpPage(tester, accounts: FakeAccountRepository([nubankDavi]));
    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();

    final accountsTop = tester.getTopLeft(find.text('Contas')).dy;
    final cardsTop = tester.getTopLeft(find.text('Cartões')).dy;
    expect(cardsTop, greaterThan(accountsTop));
    expect(tester.takeException(), isNull);
  });
}
