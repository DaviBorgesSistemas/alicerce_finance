import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late String householdId;
  late DriftTransactionRepository transactions;
  late String nubankId;
  late String interId;
  late String platinumId;
  late Map<String, Category> categoriesByCode;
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
    categoriesByCode = {
      for (final category in await DriftCategoryRepository(
        database: database,
        householdId: householdId,
      ).watchAll().first)
        category.code!: category,
    };
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  TransactionDraft purchase({
    int cents = 45990,
    DateTime? date,
    PaymentMeans? means,
    String merchant = 'Supermercado',
    String? categoryId,
    List<String> tags = const [],
    int installmentCount = 1,
    Month? statementMonth,
    TransactionDirection direction = TransactionDirection.expense,
  }) => TransactionDraft(
    direction: direction,
    amount: Money.fromCents(cents),
    date: date ?? DateTime(2026, 12, 10),
    means: means ?? AccountMeans(nubankId),
    merchant: merchant,
    categoryId: categoryId,
    tags: tags,
    installmentCount: installmentCount,
    statementMonth: statementMonth,
  );

  Future<List<Transaction>> listed([Month? month]) =>
      transactions.watchMonth(month ?? december).first;

  test('lança uma saída na conta e lista no mês', () async {
    final [id] = await transactions.create(
      purchase(categoryId: categoriesByCode['mercado']!.id),
    );

    final saved = (await listed()).single;
    expect(saved.id, id);
    expect(saved.amount, const Money.fromCents(-45990));
    expect(saved.date, DateTime(2026, 12, 10));
    expect(saved.means, AccountMeans(nubankId));
    expect(saved.statementMonth, isNull);
    expect(saved.categoryId, categoriesByCode['mercado']!.id);
  });

  test(
    'o mês lista só as datas dele, da mais antiga para a mais nova',
    () async {
      await transactions.create(purchase(date: DateTime(2026, 12, 31)));
      await transactions.create(purchase(date: DateTime(2026, 12, 1)));
      await transactions.create(purchase(date: DateTime(2026, 11, 30)));
      await transactions.create(purchase(date: DateTime(2027, 1, 1)));

      expect((await listed()).map((transaction) => transaction.date), [
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      ]);
    },
  );

  test('a gravação entra na fila de sincronização', () async {
    final [id] = await transactions.create(purchase(tags: ['Casa']));

    final outbox = await database.select(database.syncOutbox).get();
    final entities = {for (final entry in outbox) entry.entityId: entry.entity};
    expect(entities[id], 'transactions');
    expect(entities.values, containsAll(['tags', 'transaction_tags']));
  });

  test('compra no cartão grava o mês da fatura', () async {
    await transactions.create(purchase(means: CardMeans(platinumId)));

    expect((await listed()).single.statementMonth, Month(2027, 1));
  });

  test('compra parcelada cria uma parcela por mês, na mesma série', () async {
    final ids = await transactions.create(
      purchase(cents: 10000, means: CardMeans(platinumId), installmentCount: 3),
    );

    expect(ids, hasLength(3));
    final first = (await listed()).single;
    expect(first.amount, const Money.fromCents(-3334));
    expect(first.installment!.label, '1/3');
    expect(first.statementMonth, Month(2027, 1));

    final third = (await listed(Month(2027, 2))).single;
    expect(third.amount, const Money.fromCents(-3333));
    expect(third.installment!.label, '3/3');
    expect(third.installment!.seriesId, first.installment!.seriesId);
    expect(third.statementMonth, Month(2027, 3));
  });

  test('editar muda os dados e recalcula a fatura se a data mudar', () async {
    final [id] = await transactions.create(
      purchase(means: CardMeans(platinumId), tags: ['Casa', 'Férias']),
    );

    await transactions.update(
      id,
      purchase(
        cents: 50000,
        date: DateTime(2026, 12, 3),
        merchant: 'Feira',
        means: CardMeans(platinumId),
        tags: ['Férias', 'Reembolso'],
      ),
    );

    final edited = (await listed()).single;
    expect(edited.amount, const Money.fromCents(-50000));
    expect(edited.merchant, 'Feira');
    expect(edited.statementMonth, Month(2026, 12));
    expect(edited.tags, ['Férias', 'Reembolso']);
  });

  test(
    'a fatura escolhida à mão vale no lugar da calculada pela data',
    () async {
      await transactions.create(
        purchase(means: CardMeans(platinumId), statementMonth: Month(2027, 2)),
      );

      expect((await listed()).single.statementMonth, Month(2027, 2));
    },
  );

  test(
    'compra parcelada com fatura escolhida: as parcelas seguem dela',
    () async {
      await transactions.create(
        purchase(
          cents: 10000,
          means: CardMeans(platinumId),
          installmentCount: 3,
          statementMonth: Month(2027, 2),
        ),
      );

      final first = (await listed()).single;
      final third = (await listed(Month(2027, 2))).single;
      expect(first.statementMonth, Month(2027, 2));
      expect(third.statementMonth, Month(2027, 4));
    },
  );

  test('editar troca a fatura à mão e, sem escolha, volta à da data', () async {
    final [id] = await transactions.create(
      purchase(means: CardMeans(platinumId)),
    );

    await transactions.update(
      id,
      purchase(means: CardMeans(platinumId), statementMonth: Month(2027, 2)),
    );
    expect((await listed()).single.statementMonth, Month(2027, 2));

    await transactions.update(id, purchase(means: CardMeans(platinumId)));
    expect((await listed()).single.statementMonth, Month(2027, 1));
  });

  test('fatura escolhida é ignorada em lançamento de conta', () async {
    await transactions.create(purchase(statementMonth: Month(2027, 2)));

    expect((await listed()).single.statementMonth, isNull);
  });

  test('trocar o cartão pela conta apaga o mês da fatura', () async {
    final [id] = await transactions.create(
      purchase(means: CardMeans(platinumId)),
    );

    await transactions.update(id, purchase(means: AccountMeans(interId)));

    final edited = (await listed()).single;
    expect(edited.means, AccountMeans(interId));
    expect(edited.statementMonth, isNull);
  });

  test('tags com maiúsculas diferentes são a mesma tag', () async {
    await transactions.create(purchase(tags: ['Férias']));
    await transactions.create(purchase(tags: ['férias']));

    final tags = await database.select(database.tags).get();
    expect(tags.map((tag) => tag.name), ['Férias']);
  });

  test(
    'transferência cria saída e entrada ligadas, na categoria neutra',
    () async {
      final transferId = await transactions.createTransfer(
        TransferDraft(
          fromAccountId: nubankId,
          toAccountId: interId,
          amount: const Money.fromCents(150000),
          date: DateTime(2026, 12, 13),
        ),
      );

      final sides = await listed();
      expect(sides, hasLength(2));
      expect(sides.every((side) => side.transferId == transferId), isTrue);
      expect(
        sides.every(
          (side) => side.categoryId == categoriesByCode['transf']!.id,
        ),
        isTrue,
      );
      final outgoing = sides.singleWhere((side) => !side.isIncome);
      expect(outgoing.means, AccountMeans(nubankId));
      expect(outgoing.amount, const Money.fromCents(-150000));
      expect(outgoing.paymentMethod, PaymentMethod.transfer);
      final incoming = sides.singleWhere((side) => side.isIncome);
      expect(incoming.means, AccountMeans(interId));
    },
  );

  test('editar a transferência muda os dois lados', () async {
    final transferId = await transactions.createTransfer(
      TransferDraft(
        fromAccountId: nubankId,
        toAccountId: interId,
        amount: const Money.fromCents(150000),
        date: DateTime(2026, 12, 13),
      ),
    );

    await transactions.updateTransfer(
      transferId,
      TransferDraft(
        fromAccountId: interId,
        toAccountId: nubankId,
        amount: const Money.fromCents(20000),
        date: DateTime(2026, 12, 14),
        description: 'Devolução',
      ),
    );

    final reopened = await transactions.findTransfer(transferId);
    expect(reopened.fromAccountId, interId);
    expect(reopened.toAccountId, nubankId);
    expect(reopened.amount, const Money.fromCents(20000));
    expect(reopened.date, DateTime(2026, 12, 14));
    expect(reopened.description, 'Devolução');
  });

  test('um lado da transferência não é editado sozinho', () async {
    await transactions.createTransfer(
      TransferDraft(
        fromAccountId: nubankId,
        toAccountId: interId,
        amount: const Money.fromCents(150000),
        date: DateTime(2026, 12, 13),
      ),
    );
    final side = (await listed()).first;

    await expectLater(
      transactions.update(side.id, purchase()),
      throwsStateError,
    );
  });

  test(
    'excluir um lado da transferência exclui os dois; desfazer volta',
    () async {
      await transactions.createTransfer(
        TransferDraft(
          fromAccountId: nubankId,
          toAccountId: interId,
          amount: const Money.fromCents(150000),
          date: DateTime(2026, 12, 13),
        ),
      );
      final [id] = await transactions.create(purchase());
      final side = (await listed()).firstWhere(
        (transaction) => transaction.isTransfer,
      );

      final deleted = await transactions.delete([side.id]);
      expect(deleted, hasLength(2));
      expect((await listed()).map((transaction) => transaction.id), [id]);

      await transactions.restore(deleted);
      expect(await listed(), hasLength(3));
    },
  );

  test('categorizar e marcar com tag vários de uma vez', () async {
    final [first] = await transactions.create(purchase(tags: ['Casa']));
    final [second] = await transactions.create(purchase(merchant: 'Padaria'));

    await transactions.setCategory([
      first,
      second,
    ], categoriesByCode['mercado']!.id);
    await transactions.addTag([first, second], ' casa ');

    final all = await listed();
    expect(
      all.every(
        (transaction) =>
            transaction.categoryId == categoriesByCode['mercado']!.id,
      ),
      isTrue,
    );
    expect(all.map((transaction) => transaction.tags), [
      ['Casa'],
      ['Casa'], // " casa " é a tag "Casa" que já existia
    ]);
  });

  test('conta, cartão ou lançamento de outra família são recusados', () async {
    await expectLater(
      transactions.create(purchase(means: const AccountMeans('nao-existe'))),
      throwsStateError,
    );

    final [id] = await transactions.create(purchase());
    final otherFamily = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: 'outra-familia',
    );
    await expectLater(otherFamily.delete([id]), throwsStateError);
    expect(await otherFamily.watchMonth(december).first, isEmpty);
  });

  test('acha só os sem categoria semelhantes, de qualquer mês', () async {
    final [uncategorizedDecember] = await transactions.create(
      purchase(merchant: 'Padaria Pão Quente'),
    );
    final [uncategorizedNovember] = await transactions.create(
      purchase(merchant: 'padaria pao quente', date: DateTime(2026, 11, 20)),
    );
    await transactions.create(
      purchase(
        merchant: 'Padaria Pão Quente',
        categoryId: categoriesByCode.values.first.id,
      ),
    );
    await transactions.create(purchase(merchant: 'Supermercado'));
    final [deleted] = await transactions.create(
      purchase(merchant: 'Padaria Pão Quente'),
    );
    await transactions.delete([deleted]);

    final ids = await transactions.findUncategorizedMatching(
      const SimilarityKey(
        field: MatchField.merchant,
        pattern: 'padaria pao quente',
      ),
    );

    expect(
      ids,
      unorderedEquals([uncategorizedDecember, uncategorizedNovember]),
    );
  });

  test('rascunho com problema não é gravado', () async {
    await expectLater(
      transactions.create(purchase(cents: 0)),
      throwsArgumentError,
    );
    expect(await listed(), isEmpty);
  });

  group('createAll', () {
    test('lança vários de uma vez e devolve todos os ids', () async {
      final ids = await transactions.createAll([
        purchase(merchant: 'Vivo Fibra', date: DateTime(2026, 12, 12)),
        purchase(merchant: 'Escola', cents: 150000),
      ]);

      expect(ids, hasLength(2));
      expect(
        (await listed()).map((transaction) => transaction.id),
        unorderedEquals(ids),
      );
    });

    test('um rascunho com problema impede todos', () async {
      await expectLater(
        transactions.createAll([purchase(), purchase(cents: 0)]),
        throwsArgumentError,
      );
      expect(await listed(), isEmpty);
    });

    test('um erro no meio desfaz os já gravados', () async {
      await expectLater(
        transactions.createAll([
          purchase(),
          purchase(means: const AccountMeans('conta-de-outra-familia')),
        ]),
        throwsStateError,
      );
      expect(await listed(), isEmpty);
    });
  });

  group('watchRecent', () {
    test('traz os mais recentes de qualquer mês, até o limite', () async {
      await transactions.create(
        purchase(merchant: 'Padaria', date: DateTime(2026, 10, 3)),
      );
      await transactions.create(
        purchase(merchant: 'Farmácia', date: DateTime(2026, 11, 20)),
      );
      await transactions.create(
        purchase(merchant: 'Mercado', date: DateTime(2026, 12, 2)),
      );

      final recent = await transactions.watchRecent(limit: 2).first;

      expect(
        [for (final transaction in recent) transaction.merchant],
        ['Mercado', 'Farmácia'],
      );
    });

    test('excluir um lançamento tira ele da lista', () async {
      final [id] = await transactions.create(purchase(merchant: 'Padaria'));
      final updates = expectLater(
        transactions.watchRecent().map((recent) => recent.length),
        emitsInOrder([1, 0]),
      );

      await transactions.delete([id]);
      await updates;
    });
  });

  group('search', () {
    test('acha lançamentos de qualquer mês, do mais recente para o mais '
        'antigo', () async {
      await transactions.create(
        purchase(merchant: 'Padaria Pão Quente', date: DateTime(2026, 10, 3)),
      );
      await transactions.create(
        purchase(merchant: 'Padaria Pão Quente', date: DateTime(2026, 12, 10)),
      );
      await transactions.create(purchase(merchant: 'Posto Shell'));

      final found = await transactions.search('padaria');

      expect(found.map((transaction) => transaction.date), [
        DateTime(2026, 12, 10),
        DateTime(2026, 10, 3),
      ]);
    });

    test('ignora acentos e maiúsculas, nos dois sentidos', () async {
      await transactions.create(purchase(merchant: 'Café do Zé'));

      expect(await transactions.search('CAFE DO ZE'), hasLength(1));
      expect(await transactions.search('café'), hasLength(1));
    });

    test('olha também a descrição, as observações e as tags', () async {
      await transactions.create(
        TransactionDraft(
          direction: TransactionDirection.expense,
          amount: const Money.fromCents(1000),
          date: DateTime(2026, 12, 10),
          means: AccountMeans(nubankId),
          description: 'Fisioterapia da Elisa',
          notes: 'sessão de reforço',
          tags: ['Saúde da bebê'],
        ),
      );

      expect(await transactions.search('fisioterapia'), hasLength(1));
      expect(await transactions.search('reforço'), hasLength(1));
      expect(await transactions.search('bebe'), hasLength(1));
    });

    test('para no limite pedido', () async {
      for (var day = 1; day <= 5; day++) {
        await transactions.create(
          purchase(merchant: 'Padaria', date: DateTime(2026, 12, day)),
        );
      }

      final found = await transactions.search('padaria', limit: 3);

      expect(found.map((transaction) => transaction.date.day), [5, 4, 3]);
    });

    test('lançamento excluído não aparece', () async {
      final [id] = await transactions.create(purchase(merchant: 'Padaria'));
      await transactions.delete([id]);

      expect(await transactions.search('padaria'), isEmpty);
    });

    test('texto vazio ou só espaços não acha nada', () async {
      await transactions.create(purchase());

      expect(await transactions.search(''), isEmpty);
      expect(await transactions.search('   '), isEmpty);
    });

    test('traz as tags de cada lançamento achado', () async {
      await transactions.create(
        purchase(merchant: 'Pousada', tags: ['Férias']),
      );

      final found = await transactions.search('pousada');

      expect(found.single.tags, ['Férias']);
    });
  });
}
