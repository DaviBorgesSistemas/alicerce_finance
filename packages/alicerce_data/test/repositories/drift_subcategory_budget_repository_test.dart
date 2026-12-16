import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftBudgetRepository categoryBudgets;
  late DriftSubcategoryBudgetRepository subcategoryBudgets;
  late DriftTransactionRepository transactions;
  late String accountId;
  late Category casa;
  late String waterId;
  late String lightId;
  final december = Month(2026, 12);

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    casa = (await DriftCategoryRepository(
      database: database,
      householdId: householdId,
    ).watchAll().first).firstWhere((category) => category.code == 'casa');
    final catalog = DriftCategoryCatalogRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    waterId = await catalog.createSubcategory(
      casa.id,
      SubcategoryDraft(name: 'Água'),
    );
    lightId = await catalog.createSubcategory(
      casa.id,
      SubcategoryDraft(name: 'Energia'),
    );
    categoryBudgets = DriftBudgetRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    subcategoryBudgets = DriftSubcategoryBudgetRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      categoryBudgets: categoryBudgets,
    );
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    accountId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    ).create(AccountDraft(institution: 'Nubank', colorHex: '#8a05be'));
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  SubcategoryBudgetDraft draft(String id, int averageCents, int goalCents) =>
      SubcategoryBudgetDraft(
        subcategoryId: id,
        values: BudgetValues(
          average: Money.fromCents(averageCents),
          goal: Money.fromCents(goalCents),
        ),
      );

  Future<BudgetValues> categoryValues() async => BudgetHistory(
    await categoryBudgets.watchEntries().first,
  ).valuesIn(casa.id, december);

  Future<BudgetValues> subcategoryValues(String id) async =>
      BudgetHistory.ofSubcategories(
        await subcategoryBudgets.watchEntries().first,
      ).valuesIn(id, december);

  test('a categoria passa a valer a soma das subcategorias', () async {
    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 9000, 8000), draft(lightId, 21000, 18000)],
    );

    expect(
      await subcategoryValues(waterId),
      BudgetValues(
        average: const Money.fromCents(9000),
        goal: const Money.fromCents(8000),
      ),
    );
    expect(
      await categoryValues(),
      BudgetValues(
        average: const Money.fromCents(30000),
        goal: const Money.fromCents(26000),
      ),
    );
  });

  test('mudar uma subcategoria mantém a soma com as outras', () async {
    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 9000, 8000), draft(lightId, 21000, 18000)],
    );

    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 10000, 8000)],
    );

    expect((await categoryValues()).average, const Money.fromCents(31000));
    expect(
      (await subcategoryValues(lightId)).average,
      const Money.fromCents(21000),
    );
  });

  test('zerar todas tira a categoria do plano', () async {
    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 9000, 8000), draft(lightId, 21000, 18000)],
    );

    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 0, 0), draft(lightId, 0, 0)],
    );

    expect((await categoryValues()).isZero, isTrue);
  });

  test('os meses anteriores não mudam', () async {
    await subcategoryBudgets.save(
      Month(2026, 10),
      categoryId: casa.id,
      drafts: [draft(waterId, 9000, 8000)],
    );

    await subcategoryBudgets.save(
      december,
      categoryId: casa.id,
      drafts: [draft(waterId, 12000, 10000)],
    );

    final history = BudgetHistory.ofSubcategories(
      await subcategoryBudgets.watchEntries().first,
    );
    expect(
      history.valuesIn(waterId, Month(2026, 11)).average,
      const Money.fromCents(9000),
    );
    expect(
      history.valuesIn(waterId, december).average,
      const Money.fromCents(12000),
    );
  });

  test(
    'grava as subcategorias e a categoria na fila de sincronização',
    () async {
      await subcategoryBudgets.save(
        december,
        categoryId: casa.id,
        drafts: [draft(waterId, 9000, 8000)],
      );

      final entities = {
        for (final entry in await database.select(database.syncOutbox).get())
          entry.entity,
      };
      expect(entities, {'subcategory_budget_entries', 'budget_entries'});
    },
  );

  test('subcategoria de outra categoria é recusada e nada é gravado', () async {
    expect(
      subcategoryBudgets.save(
        december,
        categoryId: casa.id,
        drafts: [draft('de-outra-categoria', 9000, 8000)],
      ),
      throwsArgumentError,
    );

    expect(await subcategoryBudgets.watchEntries().first, isEmpty);
  });

  test('valor negativo é recusado', () {
    expect(
      subcategoryBudgets.save(
        december,
        categoryId: casa.id,
        drafts: [draft(waterId, -1, 0)],
      ),
      throwsArgumentError,
    );
  });

  test('soma o gasto de cada subcategoria no período', () async {
    for (final (subcategoryId, cents) in [
      (waterId, 8990),
      (waterId, 1010),
      (lightId, 21000),
    ]) {
      await transactions.create(
        TransactionDraft(
          direction: TransactionDirection.expense,
          amount: Money.fromCents(cents),
          date: DateTime(2026, 12, 5),
          means: AccountMeans(accountId),
          merchant: 'Padaria Pão Quente',
          categoryId: casa.id,
          subcategoryId: subcategoryId,
        ),
      );
    }
    await transactions.create(
      TransactionDraft(
        direction: TransactionDirection.expense,
        amount: const Money.fromCents(5000),
        date: DateTime(2026, 12, 6),
        means: AccountMeans(accountId),
        merchant: 'Padaria Pão Quente',
        categoryId: casa.id,
      ),
    );

    final spending = await subcategoryBudgets
        .watchSpending(from: december, to: december)
        .first;

    expect(spending, {
      waterId: const Money.fromCents(10000),
      lightId: const Money.fromCents(21000),
    });
  });
}
