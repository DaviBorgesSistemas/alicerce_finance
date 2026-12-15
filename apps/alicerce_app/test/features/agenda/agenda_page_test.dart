import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/agenda/agenda_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../contas/fake_repositories.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import '../patrimonio/fake_patrimonio_repositories.dart';
import '../protecao/fake_protection_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  // Domingo, 13/12/2026.
  final today = DateTime(2026, 12, 13);

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
  final nubank = Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(331839),
  );
  // Fecha dia 5, vence dia 15.
  final platinum = CreditCard(
    id: 'cartao-platinum',
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(1000000),
    billingDays: BillingDays(closingDay: 5, dueDay: 15),
    colorHex: '#820ad1',
  );

  Transaction transaction(
    String id, {
    required int cents,
    required DateTime date,
    required String merchant,
  }) => Transaction(
    id: id,
    date: date,
    amount: Money.fromCents(cents),
    means: AccountMeans(nubank.id),
    merchant: merchant,
    categoryId: casa.id,
  );

  final transactions = [
    transaction(
      'internet-out',
      cents: -9990,
      date: DateTime(2026, 10, 18),
      merchant: 'Vivo Fibra',
    ),
    transaction(
      'internet-nov',
      cents: -10990,
      date: DateTime(2026, 11, 18),
      merchant: 'Vivo Fibra',
    ),
    transaction(
      'mercado',
      cents: -45990,
      date: DateTime(2026, 12, 10),
      merchant: 'Supermercado Boa Compra',
    ),
  ];

  // Hoje é 14/12/2026: a apólice renova dia 22.
  final lifePolicy = InsurancePolicy(
    id: 'vida',
    insurer: 'Porto',
    type: InsuranceType.life,
    coverage: const Money.fromCents(50000000),
    premium: const Money.fromCents(18900),
    renewalDate: DateTime(2026, 12, 22),
  );

  // Parcela de R$ 890,00 todo dia 20.
  final carFinancing = Debt(
    id: 'carro',
    type: DebtType.financing,
    name: 'Financiamento do carro',
    institution: 'Banco do Brasil',
    balance: const Money.fromCents(3500000),
    installment: const Money.fromCents(89000),
    remainingInstallments: 36,
    dueDay: 20,
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    List<Debt> debts = const [],
    List<InsurancePolicy> policies = const [],
  }) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository(const []),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository([nubank]),
          ),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository([platinum]),
          ),
          cardStatementRepositoryProvider.overrideWithValue(
            FakeCardStatementRepository(
              totals: [
                StatementTotals(
                  cardId: platinum.id,
                  month: Month(2026, 12),
                  charged: const Money.fromCents(80000),
                  paid: Money.zero,
                ),
              ],
            ),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([casa]),
          ),
          transactionRepositoryProvider.overrideWithValue(
            FakeTransactionRepository(transactions),
          ),
          debtRepositoryProvider.overrideWithValue(FakeDebtRepository(debts)),
          insurancePolicyRepositoryProvider.overrideWithValue(
            FakeInsurancePolicyRepository(policies),
          ),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp.router(
          theme: buildAppTheme(),
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: AgendaPage()),
              ),
              GoRoute(
                path: '/patrimonio',
                builder: (_, _) =>
                    const Scaffold(body: Text('Tela Patrimônio')),
              ),
              GoRoute(
                path: '/protecao',
                builder: (_, _) => const Scaffold(body: Text('Tela Proteção')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('diz quanto falta pagar no mês e o saldo previsto', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Ainda a pagar até o fim do mês'), findsOneWidget);
    // Fatura de R$ 800,00 + internet prevista de R$ 104,90.
    expect(find.text('2 compromissos'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^R\$.904,90$')), findsOneWidget);
    // R$ 3.318,39 nas contas − R$ 904,90.
    expect(find.bySemanticsLabel(RegExp(r'2\.413,49$')), findsOneWidget);
  });

  testWidgets('os próximos 30 dias trazem a fatura e o previsto', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Próximos 30 dias'), findsOneWidget);
    expect(find.text('Fatura Nubank Platinum •••• 7772'), findsOneWidget);
    expect(find.text('Vivo Fibra'), findsOneWidget);
    expect(find.text('TER 15/12'), findsOneWidget);
  });

  group('parcelas de dívidas', () {
    testWidgets('aparecem nos próximos 30 dias, com instituição e parcelas '
        'restantes', (tester) async {
      await pumpPage(tester, debts: [carFinancing]);

      expect(find.text('Parcela · Financiamento do carro'), findsOneWidget);
      expect(
        find.textContaining('Banco do Brasil · 36 parcelas restantes'),
        findsOneWidget,
      );
      expect(find.text('SEX 20/12'), findsNothing);
    });

    testWidgets('contam no que ainda falta pagar no mês', (tester) async {
      await pumpPage(tester, debts: [carFinancing]);

      // Fatura R$ 800,00 + internet R$ 104,90 + parcela R$ 890,00.
      expect(find.text('3 compromissos'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^R\$.1\.794,90$')), findsOneWidget);
    });

    testWidgets('ficam em "Só vencimentos"', (tester) async {
      await pumpPage(tester, debts: [carFinancing]);

      await tester.tap(find.text('Só vencimentos'));
      await tester.pumpAndSettle();

      expect(find.text('Parcela · Financiamento do carro'), findsOneWidget);
    });

    testWidgets('clicar leva ao Patrimônio', (tester) async {
      await pumpPage(tester, debts: [carFinancing]);

      await tester.tap(find.text('Parcela · Financiamento do carro'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Patrimônio'), findsOneWidget);
    });
  });

  group('renovações de apólices', () {
    testWidgets('aparecem nos próximos 30 dias, com capital e prêmio', (
      tester,
    ) async {
      await pumpPage(tester, policies: [lifePolicy]);

      expect(find.text('Renovação de seguro Vida · Porto'), findsOneWidget);
      expect(
        find.textContaining('capital R\$ 500.000,00 · prêmio R\$ 189,00/mês'),
        findsOneWidget,
      );
    });

    testWidgets('não contam no que ainda falta pagar no mês', (tester) async {
      await pumpPage(tester, policies: [lifePolicy]);

      // Só a fatura de R$ 800,00 e a internet prevista de R$ 104,90.
      expect(find.text('2 compromissos'), findsOneWidget);
    });

    testWidgets('ficam em "Só vencimentos"', (tester) async {
      await pumpPage(tester, policies: [lifePolicy]);

      await tester.tap(find.text('Só vencimentos'));
      await tester.pumpAndSettle();

      expect(find.text('Renovação de seguro Vida · Porto'), findsOneWidget);
    });

    testWidgets('clicar leva à Proteção', (tester) async {
      await pumpPage(tester, policies: [lifePolicy]);

      await tester.tap(find.text('Renovação de seguro Vida · Porto'));
      await tester.pumpAndSettle();

      expect(find.text('Tela Proteção'), findsOneWidget);
    });
  });

  testWidgets('"Só vencimentos" esconde os previstos', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Só vencimentos'));
    await tester.pumpAndSettle();

    expect(find.text('Vivo Fibra'), findsNothing);
    expect(find.text('Fatura Nubank Platinum •••• 7772'), findsOneWidget);
  });

  testWidgets('escolher um dia mostra o que foi lançado nele', (tester) async {
    await pumpPage(tester);

    expect(find.text('Domingo, 13 de dezembro'), findsOneWidget);
    expect(
      find.text('Nada lançado nem previsto para este dia.'),
      findsOneWidget,
    );

    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^Quinta-feira, 10 de dezembro')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quinta-feira, 10 de dezembro'), findsOneWidget);
    expect(find.text('Supermercado Boa Compra'), findsOneWidget);
  });

  testWidgets('clicar na fatura abre o painel da fatura', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Fatura Nubank Platinum •••• 7772'));
    await tester.pumpAndSettle();

    expect(find.text('Fatura · Nubank Platinum'), findsOneWidget);
  });

  testWidgets('clicar no previsto abre o lançamento novo preenchido', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Vivo Fibra'));
    await tester.pumpAndSettle();

    expect(find.text('Novo lançamento'), findsOneWidget);
    expect(find.widgetWithText(TextField, '104,90'), findsOneWidget);
  });

  testWidgets('num mês passado, mostra o resultado em vez do que falta', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pumpAndSettle();

    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(find.text('Resultado do mês'), findsOneWidget);
    expect(find.text('Ainda a pagar até o fim do mês'), findsNothing);
    expect(find.text('Hoje'), findsOneWidget);

    await tester.tap(find.text('Hoje'));
    await tester.pumpAndSettle();

    expect(find.text('Dezembro de 2026'), findsOneWidget);
  });

  testWidgets('as setas do teclado andam entre os dias e Enter escolhe', (
    tester,
  ) async {
    await pumpPage(tester);
    final todayCell = find.bySemanticsLabel(
      RegExp(r'^Domingo, 13 de dezembro'),
    );
    // O Container da célula fica logo abaixo do foco do InkWell.
    Focus.of(
      tester.element(
        find.descendant(of: todayCell, matching: find.byType(Container)).first,
      ),
    ).requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('Segunda-feira, 21 de dezembro'), findsOneWidget);
  });
}
