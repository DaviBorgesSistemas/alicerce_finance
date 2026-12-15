import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late DriftBudgetRepository budgets;
  late DriftTransactionRepository transactions;
  late String householdId;
  late Category mercado;
  late Category lazer;
  late String accountId;
  final march = Month(2026, 3);

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    writer = await SyncedWriter.open(database);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    final categories = await DriftCategoryRepository(
      database: database,
      householdId: householdId,
    ).watchAll().first;
    mercado = categories.firstWhere((category) => category.code == 'mercado');
    lazer = categories.firstWhere((category) => category.code == 'lazer');
    accountId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    ).create(AccountDraft(institution: 'Nubank', colorHex: '#8a05be'));
    budgets = DriftBudgetRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  CategoryBudgetDraft draft(Category category, int averageCents, int goal) =>
      CategoryBudgetDraft(
        categoryId: category.id,
        values: BudgetValues(
          average: Money.fromCents(averageCents),
          goal: Money.fromCents(goal),
        ),
      );

  Future<int> storedVersionCount() async {
    final row = await database
        .customSelect(
          'SELECT COUNT(*) AS total FROM budget_entries '
          'WHERE deleted_at IS NULL',
        )
        .getSingle();
    return row.read<int>('total');
  }

  /// [cents] negativo é saída; positivo, estorno.
  Future<List<String>> spend(Category category, int cents, DateTime date) =>
      transactions.create(
        TransactionDraft(
          direction: cents < 0
              ? TransactionDirection.expense
              : TransactionDirection.income,
          amount: Money.fromCents(cents.abs()),
          date: date,
          means: AccountMeans(accountId),
          categoryId: category.id,
          merchant: 'Padaria Pão Quente',
        ),
      );

  group('gravar', () {
    test('cria a versão do mês com média e meta', () async {
      await budgets.save(march, [draft(mercado, 150000, 120000)]);

      final entry = (await budgets.watchEntries().first).single;
      expect(entry.categoryId, mercado.id);
      expect(entry.effectiveMonth, march);
      expect(entry.values.goal, const Money.fromCents(120000));
    });

    test('gravar de novo no mesmo mês troca a versão, sem duplicar', () async {
      await budgets.save(march, [draft(mercado, 150000, 120000)]);
      await budgets.save(march, [draft(mercado, 150000, 110000)]);

      final entry = (await budgets.watchEntries().first).single;
      expect(entry.values.goal, const Money.fromCents(110000));
    });

    test(
      'gravar em outro mês cria uma versão nova e mantém a antiga',
      () async {
        await budgets.save(Month(2026, 1), [draft(mercado, 140000, 140000)]);
        await budgets.save(march, [draft(mercado, 150000, 120000)]);

        final history = BudgetHistory(await budgets.watchEntries().first);
        expect(history.valuesIn(mercado.id, Month(2026, 2)).goal.cents, 140000);
        expect(history.valuesIn(mercado.id, march).goal.cents, 120000);
      },
    );

    test('valores iguais aos que já valem não criam versão', () async {
      await budgets.save(Month(2026, 1), [draft(mercado, 140000, 140000)]);
      await budgets.save(march, [
        draft(mercado, 140000, 140000),
        draft(lazer, 0, 0),
      ]);

      expect(await storedVersionCount(), 1);
    });

    test('zerar uma categoria grava uma versão zerada', () async {
      await budgets.save(Month(2026, 1), [draft(mercado, 140000, 140000)]);
      await budgets.save(march, [draft(mercado, 0, 0)]);

      final history = BudgetHistory(await budgets.watchEntries().first);
      expect(history.valuesIn(mercado.id, march), BudgetValues.zero);
      expect(await storedVersionCount(), 2);
    });

    test('valor negativo é recusado e nada é gravado', () async {
      await expectLater(
        budgets.save(march, [
          draft(lazer, 50000, 30000),
          draft(mercado, -1, 0),
        ]),
        throwsArgumentError,
      );

      expect(await storedVersionCount(), 0);
    });

    test('a gravação entra na fila de sincronização', () async {
      await budgets.save(march, [draft(mercado, 150000, 120000)]);

      final queued = await database
          .customSelect(
            'SELECT COUNT(*) AS total FROM sync_outbox WHERE entity = ?1',
            variables: [Variable('budget_entries')],
          )
          .getSingle();
      expect(queued.read<int>('total'), 1);
    });
  });

  group('gasto por categoria', () {
    test('soma as saídas do período, descontando estornos', () async {
      await spend(mercado, -45990, DateTime(2026, 3, 5));
      await spend(mercado, -12000, DateTime(2026, 3, 20));
      await spend(mercado, 2000, DateTime(2026, 3, 21));
      await spend(lazer, -8000, DateTime(2026, 3, 31));

      final spending = await budgets
          .watchSpending(from: march, to: march)
          .first;

      expect(spending, {
        mercado.id: const Money.fromCents(55990),
        lazer.id: const Money.fromCents(8000),
      });
    });

    test('lançamentos fora do período e excluídos não entram', () async {
      await spend(mercado, -10000, DateTime(2026, 2, 28));
      await spend(mercado, -20000, DateTime(2026, 4, 1));
      final [deletedId] = await spend(mercado, -30000, DateTime(2026, 3, 10));
      await transactions.delete([deletedId]);

      final spending = await budgets
          .watchSpending(from: march, to: march)
          .first;

      expect(spending, isEmpty);
    });

    test('o período pode ser o ano inteiro', () async {
      await spend(mercado, -10000, DateTime(2026, 1, 2));
      await spend(mercado, -20000, DateTime(2026, 12, 31));

      final spending = await budgets
          .watchSpending(from: Month(2026, 1), to: Month(2026, 12))
          .first;

      expect(spending[mercado.id], const Money.fromCents(30000));
    });
  });
}
