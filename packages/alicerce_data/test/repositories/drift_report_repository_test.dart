import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late DriftReportRepository reports;
  late DriftTransactionRepository transactions;
  late Category mercado;
  late Category salario;
  late String nubankId;
  late String interId;
  late String householdId;
  final november = Month(2026, 11);
  final december = Month(2026, 12);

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
    salario = categories.firstWhere(
      (category) => category.group.kind == CategoryGroupKind.income,
    );
    final accounts = DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    nubankId = await accounts.create(
      AccountDraft(institution: 'Nubank', colorHex: '#8a05be'),
    );
    interId = await accounts.create(
      AccountDraft(institution: 'Inter', colorHex: '#ff7a00'),
    );
    reports = DriftReportRepository(
      database: database,
      householdId: householdId,
    );
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  /// [cents] negativo é saída; positivo, entrada.
  Future<String> launch(
    int cents,
    DateTime date, {
    Category? category,
    List<String> tags = const [],
  }) async {
    final [id] = await transactions.create(
      TransactionDraft(
        direction: cents < 0
            ? TransactionDirection.expense
            : TransactionDirection.income,
        amount: Money.fromCents(cents.abs()),
        date: date,
        means: AccountMeans(nubankId),
        categoryId: category?.id,
        merchant: 'Supermercado Boa Compra',
        tags: tags,
      ),
    );
    return id;
  }

  group('anos com lançamentos', () {
    test('lista cada ano uma vez, do mais novo ao mais antigo', () async {
      await launch(-1000, DateTime(2024, 5, 1), category: mercado);
      await launch(-2000, DateTime(2026, 1, 10), category: mercado);
      await launch(-3000, DateTime(2026, 12, 20), category: mercado);

      expect(await reports.watchYearsWithTransactions().first, [2026, 2024]);
    });

    test('sem lançamentos não há anos', () async {
      expect(await reports.watchYearsWithTransactions().first, isEmpty);
    });

    test('lançamento excluído não conta', () async {
      final id = await launch(-1000, DateTime(2023, 3, 1), category: mercado);
      await transactions.delete([id]);

      expect(await reports.watchYearsWithTransactions().first, isEmpty);
    });
  });

  group('renda por titular', () {
    late String anaId;
    late String daviId;

    setUp(() async {
      final people = await DriftPersonRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      ).watchAll().first;
      anaId = people.firstWhere((person) => person.name == 'Ana').id;
      daviId = people.firstWhere((person) => person.name == 'Davi').id;
    });

    Future<void> launchIncome(int cents, DateTime date, {String? personId}) =>
        transactions.create(
          TransactionDraft(
            direction: TransactionDirection.income,
            amount: Money.fromCents(cents),
            date: date,
            means: AccountMeans(nubankId),
            categoryId: salario.id,
            merchant: 'Empresa Exemplo',
            personId: personId,
          ),
        );

    test('soma a renda de cada titular em cada mês', () async {
      await launchIncome(800000, DateTime(2026, 11, 5), personId: anaId);
      await launchIncome(150000, DateTime(2026, 11, 20), personId: anaId);
      await launchIncome(300000, DateTime(2026, 11, 7), personId: daviId);
      await launchIncome(820000, DateTime(2026, 12, 5), personId: anaId);

      final incomes = await reports
          .watchIncomeByPerson(from: november, to: december)
          .first;

      expect(
        {
          for (final income in incomes)
            '${income.month} ${income.personId}': income.income.cents,
        },
        {
          '2026-11 $anaId': 950000,
          '2026-11 $daviId': 300000,
          '2026-12 $anaId': 820000,
        },
      );
    });

    test('renda sem titular vem com o titular vazio', () async {
      await launchIncome(100000, DateTime(2026, 12, 5));

      final incomes = await reports
          .watchIncomeByPerson(from: november, to: december)
          .first;

      expect(incomes.single.personId, isNull);
      expect(incomes.single.income.cents, 100000);
    });

    test('só conta categorias de entrada e o período pedido', () async {
      await launch(-45990, DateTime(2026, 12, 5), category: mercado);
      await launch(1000, DateTime(2026, 12, 6));
      await launchIncome(500000, DateTime(2026, 10, 31), personId: anaId);

      final incomes = await reports
          .watchIncomeByPerson(from: november, to: december)
          .first;

      expect(incomes, isEmpty);
    });
  });

  group('totais por categoria e mês', () {
    test('separa entradas e saídas de cada categoria em cada mês', () async {
      await launch(-45990, DateTime(2026, 11, 5), category: mercado);
      await launch(2000, DateTime(2026, 11, 6), category: mercado);
      await launch(-12000, DateTime(2026, 12, 1), category: mercado);
      await launch(1200000, DateTime(2026, 12, 5), category: salario);

      final totals = await reports
          .watchCategoryTotals(from: november, to: december)
          .first;

      final byKey = {
        for (final total in totals)
          '${total.month} ${total.categoryId}': (
            total.income.cents,
            total.expense.cents,
          ),
      };
      expect(byKey, {
        '2026-11 ${mercado.id}': (2000, 45990),
        '2026-12 ${mercado.id}': (0, 12000),
        '2026-12 ${salario.id}': (1200000, 0),
      });
    });

    test('sem categoria vem com a categoria vazia', () async {
      await launch(-5000, DateTime(2026, 12, 3));

      final total =
          (await reports
                  .watchCategoryTotals(from: december, to: december)
                  .first)
              .single;

      expect(total.categoryId, isNull);
      expect(total.expense, const Money.fromCents(5000));
    });

    test('transferências, excluídos e fora do período não entram', () async {
      await transactions.createTransfer(
        TransferDraft(
          fromAccountId: nubankId,
          toAccountId: interId,
          amount: const Money.fromCents(150000),
          date: DateTime(2026, 12, 13),
        ),
      );
      final deletedId = await launch(-30000, DateTime(2026, 12, 10));
      await transactions.delete([deletedId]);
      await launch(-10000, DateTime(2026, 10, 31), category: mercado);
      await launch(-20000, DateTime(2027, 1, 1), category: mercado);

      final totals = await reports
          .watchCategoryTotals(from: november, to: december)
          .first;

      expect(totals, isEmpty);
    });

    test('a soma usa um índice, sem varrer a tabela', () async {
      final plan = await database
          .customSelect(
            'EXPLAIN QUERY PLAN '
            'SELECT substr(date, 1, 7) AS month, category_id, '
            '  SUM(MAX(amount_cents, 0)), -SUM(MIN(amount_cents, 0)) '
            'FROM transactions '
            'WHERE household_id = ?1 AND deleted_at IS NULL '
            '  AND transfer_id IS NULL AND date BETWEEN ?2 AND ?3 '
            'GROUP BY month, category_id',
            variables: [
              Variable('h1'),
              Variable('2026-06-01'),
              Variable('2026-12-31'),
            ],
          )
          .get();

      final details = plan.map((row) => row.read<String>('detail')).join();
      expect(details, contains('USING INDEX'));
    });
  });

  group('totais por tag', () {
    test('soma entradas, saídas e lançamentos de cada tag', () async {
      await launch(-250000, DateTime(2026, 12, 2), tags: ['Férias']);
      await launch(-80000, DateTime(2026, 12, 3), tags: ['Férias', 'Praia']);
      await launch(30000, DateTime(2026, 12, 4), tags: ['Férias']);

      final tags = await reports
          .watchTagTotals(from: december, to: december)
          .first;

      expect(
        [
          for (final tag in tags)
            (
              tag.name,
              tag.transactionCount,
              tag.income.cents,
              tag.expense.cents,
            ),
        ],
        [('Férias', 3, 30000, 330000), ('Praia', 1, 0, 80000)],
      );
    });

    test('lançamento fora do período ou excluído não entra', () async {
      await launch(-10000, DateTime(2026, 11, 30), tags: ['Férias']);
      final deletedId = await launch(
        -20000,
        DateTime(2026, 12, 2),
        tags: ['Férias'],
      );
      await transactions.delete([deletedId]);

      final tags = await reports
          .watchTagTotals(from: december, to: december)
          .first;

      expect(tags, isEmpty);
    });
  });
}
