import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late String nubankId;
  late String platinumId;
  late String statementPaymentCategoryId;
  late DriftTransactionRepository transactions;
  late DriftCardStatementRepository statements;
  final january = Month(2027, 1);

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    nubankId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    ).create(AccountDraft(institution: 'Nubank', colorHex: '#8a05be'));
    // Fecha dia 5, vence dia 15: compra de 10/12 entra na fatura de janeiro.
    platinumId =
        await DriftCreditCardRepository(
          database: database,
          writer: writer,
          householdId: householdId,
        ).create(
          CreditCardDraft(
            name: 'Nubank Platinum',
            lastFourDigits: '7772',
            closingDay: 5,
            dueDay: 15,
            colorHex: '#820ad1',
          ),
        );
    final categories = await DriftCategoryRepository(
      database: database,
      householdId: householdId,
    ).watchAll().first;
    statementPaymentCategoryId = categories
        .firstWhere(
          (category) => category.code == DefaultCategoryCodes.statementPayment,
        )
        .id;
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    statements = DriftCardStatementRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  Future<void> buyOnCard(int cents, {DateTime? date}) => transactions.create(
    TransactionDraft(
      direction: TransactionDirection.expense,
      amount: Money.fromCents(cents),
      date: date ?? DateTime(2026, 12, 10),
      means: CardMeans(platinumId),
      merchant: 'Supermercado',
    ),
  );

  StatementPaymentDraft payment(int cents) => StatementPaymentDraft(
    cardId: platinumId,
    statementMonth: january,
    accountId: nubankId,
    amount: Money.fromCents(cents),
    date: DateTime(2027, 1, 15),
  );

  test('o total da fatura soma as compras do mesmo mês da fatura', () async {
    await buyOnCard(45990);
    await buyOnCard(10010, date: DateTime(2027, 1, 3));
    await buyOnCard(7000, date: DateTime(2027, 1, 20)); // fatura de fevereiro

    final totals = await statements.watchTotals().first;

    final januaryTotals = totals.singleWhere((total) => total.month == january);
    expect(januaryTotals.charged, const Money.fromCents(56000));
    expect(januaryTotals.paid, Money.zero);
    expect(totals, hasLength(2));
  });

  test(
    'pagar a fatura cria uma saída na conta e um crédito no cartão',
    () async {
      await buyOnCard(56000);

      final paymentId = await statements.pay(payment(56000));

      final inJanuary = await statements
          .watchStatement(platinumId, january)
          .first;
      final credit = inJanuary.singleWhere((t) => t.isStatementPayment);
      expect(credit.amount, const Money.fromCents(56000));
      expect(credit.transferId, paymentId);
      expect(credit.categoryId, statementPaymentCategoryId);
      final inAccount = await transactions.watchMonth(january).first;
      final debit = inAccount.singleWhere((t) => t.means is AccountMeans);
      expect(debit.amount, const Money.fromCents(-56000));
      expect(debit.isStatementPayment, isTrue);
      expect(debit.transferId, paymentId);
    },
  );

  test('a busca marca como pagamento de fatura os dois lados do '
      'pagamento', () async {
    await buyOnCard(56000);
    await statements.pay(payment(56000));

    final found = await transactions.search('pagamento da fatura');

    expect(found, hasLength(2));
    expect(
      found.every((transaction) => transaction.isStatementPayment),
      isTrue,
    );
  });

  test('o pagamento abate a fatura sem apagar as compras', () async {
    await buyOnCard(56000);

    await statements.pay(payment(20000));

    final total = (await statements.watchTotals().first).single;
    expect(total.charged, const Money.fromCents(56000));
    expect(total.paid, const Money.fromCents(20000));
  });

  test('o pagamento não conta como gasto nem renda no mês', () async {
    await buyOnCard(56000);
    await statements.pay(payment(56000));

    final month = await transactions.watchMonth(january).first;
    final summary = MonthSummary.of(month, {
      statementPaymentCategoryId: Category(
        id: statementPaymentCategoryId,
        name: 'Pagamento fatura de cartão',
        group: const CategoryGroup(
          id: 'g',
          name: 'Neutra',
          kind: CategoryGroupKind.neutral,
          colorHex: '#9aa39e',
        ),
      ),
    });
    expect(summary.expense, Money.zero);
    expect(summary.income, Money.zero);
  });

  test(
    'excluir um lado do pagamento exclui o outro e reabre a fatura',
    () async {
      await buyOnCard(56000);
      await statements.pay(payment(56000));
      final debit = (await transactions.watchMonth(january).first).singleWhere(
        (t) => t.means is AccountMeans,
      );

      final deleted = await transactions.delete([debit.id]);

      expect(deleted, hasLength(2));
      final total = (await statements.watchTotals().first).single;
      expect(total.paid, Money.zero);
    },
  );

  test('pagamento de fatura não se edita como transferência', () async {
    await buyOnCard(56000);
    final paymentId = await statements.pay(payment(56000));

    expect(() => transactions.findTransfer(paymentId), throwsStateError);
  });

  test('sem conta o pagamento é recusado', () async {
    final draft = StatementPaymentDraft(
      cardId: platinumId,
      statementMonth: january,
      accountId: null,
      amount: const Money.fromCents(1000),
      date: DateTime(2027, 1, 15),
    );

    expect(() => statements.pay(draft), throwsArgumentError);
  });

  test('o pagamento entra na fila de sincronização', () async {
    await buyOnCard(56000);
    final before = (await database.select(database.syncOutbox).get()).length;

    await statements.pay(payment(56000));

    final after = (await database.select(database.syncOutbox).get()).length;
    expect(after - before, 2);
  });
}
