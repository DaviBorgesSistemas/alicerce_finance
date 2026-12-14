import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/contas/contas_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';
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
