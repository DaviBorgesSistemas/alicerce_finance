import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late String householdId;
  late DriftStatementImportRepository imports;
  late DriftTransactionRepository transactions;
  late String nubankId;
  late String interId;
  late String platinumId;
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
    // Fecha dia 5: compra de 10/12 entra na fatura de janeiro.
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
    imports = DriftStatementImportRepository(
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

  StatementEntry entry(
    String description,
    int cents, {
    int day = 5,
    String? externalId,
  }) => StatementEntry(
    date: DateTime(2026, 12, day),
    amount: Money.fromCents(cents),
    description: description,
    externalId: externalId,
  );

  Future<StatementImportResult> importInto(
    PaymentMeans means,
    List<StatementEntry> entries, {
    String? fileSha256,
  }) => imports.import(
    entriesByMeans: {means: entries},
    source: StatementSource.csv,
    fileName: 'extrato.csv',
    fileSha256: fileSha256,
  );

  Future<List<Transaction>> listed() => transactions.watchMonth(december).first;

  test('grava os lançamentos novos na conta, marcados com o lote', () async {
    final result = await importInto(AccountMeans(nubankId), [
      entry('PADARIA PAO QUENTE', -2500, externalId: 'id-1'),
      entry('SALARIO', 350000, day: 6),
    ]);

    expect(result.insertedCount, 2);
    expect(result.duplicateCount, 0);
    final saved = await listed();
    expect(saved.map((t) => t.description), ['PADARIA PAO QUENTE', 'SALARIO']);
    expect(saved.map((t) => t.amount.cents), [-2500, 350000]);
    expect(saved.every((t) => t.categoryId == null), isTrue);
    final batch = await database
        .customSelect('SELECT * FROM import_batches')
        .getSingle();
    expect(batch.read<String>('id'), result.batchIds.single);
    expect(batch.read<String>('source'), 'csv');
    expect(batch.read<String>('account_id'), nubankId);
    expect(batch.read<int>('total_rows'), 2);
    expect(batch.read<int>('inserted'), 2);
    final linked = await database
        .customSelect(
          'SELECT COUNT(*) AS n FROM transactions WHERE import_batch_id = ?',
          variables: [Variable(result.batchIds.single)],
        )
        .getSingle();
    expect(linked.read<int>('n'), 2);
  });

  test('importar o mesmo arquivo de novo não repete nada', () async {
    final entries = [
      entry('PADARIA PAO QUENTE', -2500),
      entry('SALARIO', 350000, day: 6),
    ];
    await importInto(AccountMeans(nubankId), entries);

    final second = await importInto(AccountMeans(nubankId), entries);

    expect(second.insertedCount, 0);
    expect(second.duplicateCount, 2);
    expect(await listed(), hasLength(2));
  });

  test(
    'duas compras idênticas no mesmo dia entram as duas, uma vez só',
    () async {
      final entries = [entry('CAFE', -500), entry('CAFE', -500)];

      final first = await importInto(AccountMeans(nubankId), entries);
      final again = await importInto(AccountMeans(nubankId), entries);

      expect(first.insertedCount, 2);
      expect(again.insertedCount, 0);
      expect(again.duplicateCount, 2);
    },
  );

  test('arquivo que se sobrepõe ao anterior só traz o que falta', () async {
    await importInto(AccountMeans(nubankId), [entry('CAFE', -500)]);

    final result = await importInto(AccountMeans(nubankId), [
      entry('CAFE', -500),
      entry('CAFE', -500),
      entry('PAO', -300),
    ]);

    expect(result.insertedCount, 2);
    expect(result.duplicateCount, 1);
  });

  test(
    'o identificador do banco reconhece o lançamento mesmo mudando o texto',
    () async {
      await importInto(AccountMeans(nubankId), [
        entry('PADARIA', -2500, externalId: 'id-1'),
      ]);

      final result = await importInto(AccountMeans(nubankId), [
        entry('PADARIA PAO QUENTE LTDA', -2500, externalId: 'id-1'),
      ]);

      expect(result.insertedCount, 0);
      expect(result.duplicateCount, 1);
    },
  );

  test('o mesmo identificador repetido no arquivo entra uma vez', () async {
    final result = await importInto(AccountMeans(nubankId), [
      entry('A', -100, externalId: 'id-1'),
      entry('B', -200, day: 6, externalId: 'id-1'),
    ]);

    expect(result.insertedCount, 1);
    expect(result.duplicateCount, 1);
  });

  test(
    'lançamento importado e excluído não volta ao importar de novo',
    () async {
      final entries = [entry('PADARIA', -2500, externalId: 'id-1')];
      await importInto(AccountMeans(nubankId), entries);
      final [saved] = await listed();
      await transactions.delete([saved.id]);

      final result = await importInto(AccountMeans(nubankId), entries);

      expect(result.insertedCount, 0);
      expect(await listed(), isEmpty);
    },
  );

  test('cada conta tem os seus duplicados', () async {
    final entries = [entry('PADARIA', -2500, externalId: 'id-1')];
    await importInto(AccountMeans(nubankId), entries);

    final inInter = await importInto(AccountMeans(interId), entries);

    expect(inInter.insertedCount, 1);
  });

  test('no cartão, calcula o mês da fatura pela data de compra', () async {
    await importInto(CardMeans(platinumId), [entry('LOJA', -8990, day: 10)]);

    final [saved] = await transactions.watchMonth(december).first;
    expect(saved.means, CardMeans(platinumId));
    expect(saved.statementMonth, Month(2027, 1));
  });

  test(
    'categoriza pelas regras, comparando o texto sem acento e maiúsculas',
    () async {
      final categories = await DriftCategoryRepository(
        database: database,
        householdId: householdId,
      ).watchAll().first;
      final groceries = categories.first;
      await DriftCategorizationRuleRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      ).remember(
        const SimilarityKey(
          field: MatchField.merchant,
          pattern: 'padaria pao quente',
        ),
        groceries.id,
      );

      final result = await importInto(AccountMeans(nubankId), [
        entry('PADARIA  PÃO QUENTE', -2500),
        entry('OUTRA COISA', -1000, day: 6),
      ]);

      expect(result.categorizedCount, 1);
      final saved = await listed();
      expect(saved.first.categoryId, groceries.id);
      expect(saved.last.categoryId, isNull);
    },
  );

  test(
    'categoriza também pelas regras "contém" e "começa com", a mais específica primeiro',
    () async {
      final categories = await DriftCategoryRepository(
        database: database,
        householdId: householdId,
      ).watchAll().first;
      final food = categories[0];
      final transport = categories[1];
      final rules = DriftCategorizationRuleRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      );
      await rules.create(
        CategorizationRuleDraft(
          text: 'uber',
          matchType: MatchType.contains,
          categoryId: transport.id,
        ),
      );
      await rules.create(
        CategorizationRuleDraft(
          text: 'uber eats',
          matchType: MatchType.startsWith,
          categoryId: food.id,
        ),
      );

      await importInto(AccountMeans(nubankId), [
        entry('UBER *TRIP SAO PAULO', -1800),
        entry('Uber Eats Pedido', -4200, day: 6),
        entry('SEM REGRA', -1000, day: 7),
      ]);

      final byDescription = {
        for (final saved in await listed()) saved.description: saved.categoryId,
      };
      expect(byDescription['UBER *TRIP SAO PAULO'], transport.id);
      expect(byDescription['Uber Eats Pedido'], food.id);
      expect(byDescription['SEM REGRA'], isNull);
    },
  );

  test(
    'a prévia conta novos e repetidos, e avisa do arquivo já importado',
    () async {
      final entries = [entry('CAFE', -500), entry('PAO', -300, day: 6)];
      final before = await imports.preview({
        AccountMeans(nubankId): entries,
      }, fileSha256: 'abc');
      await importInto(AccountMeans(nubankId), [
        entries.first,
      ], fileSha256: 'abc');

      final after = await imports.preview({
        AccountMeans(nubankId): entries,
      }, fileSha256: 'abc');
      final otherAccount = await imports.preview({
        AccountMeans(interId): entries,
      }, fileSha256: 'abc');

      expect((before.newCount, before.duplicateCount), (2, 0));
      expect(before.isFileAlreadyImported, isFalse);
      expect((after.newCount, after.duplicateCount), (1, 1));
      expect(after.isFileAlreadyImported, isTrue);
      expect(otherAccount.isFileAlreadyImported, isFalse);
    },
  );

  test('a importação entra na fila de sincronização', () async {
    await importInto(AccountMeans(nubankId), [entry('CAFE', -500)]);

    final queued = await database
        .customSelect(
          'SELECT entity FROM sync_outbox '
          "WHERE entity IN ('import_batches', 'transactions')",
        )
        .get();
    expect(queued.map((row) => row.read<String>('entity')).toSet(), {
      'import_batches',
      'transactions',
    });
  });

  test('conta que não existe é recusada, sem gravar nada', () async {
    await expectLater(
      importInto(const AccountMeans('nao-existe'), [entry('CAFE', -500)]),
      throwsStateError,
    );

    final batches = await database
        .customSelect('SELECT COUNT(*) AS n FROM import_batches')
        .getSingle();
    expect(batches.read<int>('n'), 0);
  });

  test('lançamento de planilha entra com categoria, estabelecimento e tag, '
      'no lote "planilha"', () async {
    final result = await imports.import(
      source: StatementSource.spreadsheet,
      entriesByMeans: {
        AccountMeans(nubankId): [
          StatementEntry(
            date: DateTime(2026, 12, 5),
            amount: const Money.fromCents(-4799),
            description: 'Telefone',
            merchant: 'TIM',
            tagName: 'Fixas',
            classificationName: 'Despesas obrigatórias',
            categoryName: 'Casa',
          ),
          StatementEntry(
            date: DateTime(2026, 12, 6),
            amount: const Money.fromCents(-1000),
            description: 'Categoria que não existe',
            classificationName: 'Despesas obrigatórias',
            categoryName: 'Inexistente',
          ),
        ],
      },
    );

    expect(result.insertedCount, 2);
    expect(result.categorizedCount, 1);
    final saved = await listed();
    final phone = saved.singleWhere((t) => t.description == 'Telefone');
    expect(phone.merchant, 'TIM');
    expect(phone.tags, ['Fixas']);
    final category = await database
        .customSelect(
          'SELECT code FROM categories WHERE id = ?',
          variables: [Variable(phone.categoryId)],
        )
        .getSingle();
    expect(category.read<String>('code'), 'casa');
    expect(
      saved
          .singleWhere((t) => t.description.startsWith('Categoria'))
          .categoryId,
      isNull,
    );
    final batch = await database
        .customSelect('SELECT source FROM import_batches')
        .getSingle();
    expect(batch.read<String>('source'), 'planilha');
  });

  test('importar a mesma planilha de novo não repete os lançamentos', () async {
    final entries = [
      StatementEntry(
        date: DateTime(2026, 12, 5),
        amount: const Money.fromCents(-4799),
        description: 'Telefone',
        classificationName: 'Despesas obrigatórias',
        categoryName: 'Casa',
      ),
    ];
    Future<StatementImportResult> importSpreadsheet() => imports.import(
      entriesByMeans: {AccountMeans(nubankId): entries},
      source: StatementSource.spreadsheet,
    );

    await importSpreadsheet();
    final second = await importSpreadsheet();

    expect(second.insertedCount, 0);
    expect(second.duplicateCount, 1);
  });

  test('grava cada lançamento na conta dele, um lote por conta', () async {
    final result = await imports.import(
      source: StatementSource.spreadsheet,
      entriesByMeans: {
        AccountMeans(nubankId): [entry('Fatura Ana', -155379)],
        AccountMeans(interId): [entry('Mercado', -1000), entry('Luz', -2000)],
      },
    );

    expect(result.insertedCount, 3);
    expect(result.batchIds, hasLength(2));
    final saved = await transactions.watchMonth(december).first;
    expect(
      {for (final saved in saved) saved.description: saved.means},
      {
        'Fatura Ana': AccountMeans(nubankId),
        'Mercado': AccountMeans(interId),
        'Luz': AccountMeans(interId),
      },
    );
  });

  test('se uma das contas não existe, não grava em nenhuma', () async {
    await expectLater(
      imports.import(
        source: StatementSource.spreadsheet,
        entriesByMeans: {
          AccountMeans(nubankId): [entry('Mercado', -1000)],
          const AccountMeans('nao-existe'): [entry('Luz', -2000)],
        },
      ),
      throwsStateError,
    );

    expect(await transactions.watchMonth(december).first, isEmpty);
  });

  group('fatura do cartão pelo período do arquivo', () {
    // Como no Nubank: fecha dia 5, e a compra do dia 5 abre a fatura nova.
    final period = StatementFilePeriod(
      firstDay: DateTime(2026, 12, 5),
      lastDay: DateTime(2027, 1, 5),
      balanceDue: const Money.fromCents(130919),
    );
    final entries = [
      entry('Mercado', -53647, day: 5, externalId: 'c-1'),
      entry('Farmácia', -81072, day: 9, externalId: 'c-2'),
      entry('Pagamento recebido', 3800, day: 6, externalId: 'p-1'),
      entry('Pagamento recebido', 298337, day: 6, externalId: 'p-2'),
    ];

    Future<StatementImportResult> importCard({StatementFilePeriod? period}) =>
        imports.import(
          entriesByMeans: {CardMeans(platinumId): entries},
          source: StatementSource.ofx,
          cardPeriod: period,
        );

    Future<Map<String, (int, int)>> totals() async {
      final all = await DriftCardStatementRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      ).watchTotals().first;
      return {
        for (final total in all)
          '${total.month}': (total.charged.cents, total.paid.cents),
      };
    }

    const expected = {'2026-12': (0, 298337), '2027-01': (134719, 3800)};

    test('compras ficam na fatura do arquivo e pagamentos não são '
        'estorno', () async {
      await importCard(period: period);

      expect(await totals(), expected);
    });

    test('importar de novo com o período corrige o que estava na fatura '
        'errada, sem repetir', () async {
      // Sem período, a compra do dia do fechamento cai em dezembro.
      await importCard();
      expect((await totals())['2026-12']?.$1, 53647);

      final preview = await imports.preview({
        CardMeans(platinumId): entries,
      }, cardPeriod: period);
      final result = await importCard(period: period);

      expect(preview.correctedCount, 2);
      expect((result.insertedCount, result.correctedCount), (0, 2));
      expect(await totals(), expected);
      expect((await importCard(period: period)).correctedCount, 0);
    });
  });
}
