import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../categorias/fake_category_catalog.dart';
import '../contas/fake_repositories.dart';
import 'fake_lancamentos_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  // Fecha dia 5: a compra de 10/12/2026 entra na fatura de janeiro de 2027.
  final card = CreditCard(
    id: 'card-platinum',
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(885000),
    billingDays: const BillingDays(closingDay: 5, dueDay: 15),
    colorHex: '#820ad1',
  );

  Transaction cardPurchase({required Month statementMonth}) => Transaction(
    id: 'tx-loja',
    date: DateTime(2026, 12, 10),
    amount: const Money.fromCents(-45990),
    means: CardMeans(card.id),
    statementMonth: statementMonth,
    merchant: 'Loja de móveis',
  );

  Future<FakeTransactionRepository> openEdit(
    WidgetTester tester,
    Transaction transaction,
  ) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeTransactionRepository([transaction]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository(const []),
          ),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(const []),
          ),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository([card]),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(const []),
          ),
          categoryCatalogRepositoryProvider.overrideWithValue(
            FakeCategoryCatalog(groups: const [], categories: const []),
          ),
          transactionRepositoryProvider.overrideWithValue(repository),
          categorizationRuleRepositoryProvider.overrideWithValue(
            FakeCategorizationRuleRepository(),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 13)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: LancamentosPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loja de móveis'));
    await tester.pumpAndSettle();
    return repository;
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Salvar lançamento'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra a fatura calculada pela data e salva sem fixar o mês', (
    tester,
  ) async {
    final repository = await openEdit(
      tester,
      cardPurchase(statementMonth: Month(2027, 1)),
    );

    expect(find.text('janeiro de 2027 (pela data)'), findsOneWidget);
    await save(tester);

    expect(repository.updates.single.draft.statementMonth, isNull);
  });

  testWidgets('escolher outro mês grava a fatura escolhida', (tester) async {
    final repository = await openEdit(
      tester,
      cardPurchase(statementMonth: Month(2027, 1)),
    );

    await tester.tap(find.text('janeiro de 2027 (pela data)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fevereiro de 2027').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Fatura escolhida por você'), findsOneWidget);
    await save(tester);

    expect(repository.updates.single.draft.statementMonth, Month(2027, 2));
  });

  testWidgets('a fatura ajustada antes continua escolhida ao reabrir', (
    tester,
  ) async {
    final repository = await openEdit(
      tester,
      cardPurchase(statementMonth: Month(2027, 2)),
    );

    expect(find.text('fevereiro de 2027'), findsOneWidget);
    await save(tester);

    expect(repository.updates.single.draft.statementMonth, Month(2027, 2));
  });

  testWidgets('voltar para "pela data" tira a escolha', (tester) async {
    final repository = await openEdit(
      tester,
      cardPurchase(statementMonth: Month(2027, 2)),
    );

    await tester.tap(find.text('fevereiro de 2027'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('janeiro de 2027 (pela data)').last);
    await tester.pumpAndSettle();
    await save(tester);

    expect(repository.updates.single.draft.statementMonth, isNull);
  });
}
