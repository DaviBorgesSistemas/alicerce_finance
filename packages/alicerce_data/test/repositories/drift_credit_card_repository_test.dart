import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftAccountRepository accounts;
  late DriftCreditCardRepository cards;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    accounts = DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    cards = DriftCreditCardRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  CreditCardDraft platinum({String? paymentAccountId, int closingDay = 5}) =>
      CreditCardDraft(
        name: 'Nubank Platinum',
        lastFourDigits: '4321',
        closingDay: closingDay,
        dueDay: 15,
        limit: const Money.fromCents(1200000),
        colorHex: '#3a3a3a',
        paymentAccountId: paymentAccountId,
      );

  Future<List<CreditCard>> listed() => cards.watchAll().first;

  test(
    'cadastra o cartão com fechamento, vencimento e conta que paga',
    () async {
      final accountId = await accounts.create(
        AccountDraft(institution: 'Nubank', colorHex: '#8a05be'),
      );

      final id = await cards.create(platinum(paymentAccountId: accountId));

      final card = (await listed()).single;
      expect(card.id, id);
      expect(card.lastFourDigits, '4321');
      expect(card.limit, const Money.fromCents(1200000));
      expect(card.billingDays, const BillingDays(closingDay: 5, dueDay: 15));
      expect(card.paymentAccountId, accountId);
    },
  );

  test('editar troca o dia de fechamento', () async {
    final id = await cards.create(platinum());

    await cards.update(id, platinum(closingDay: 28));

    expect((await listed()).single.billingDays.closingDay, 28);
  });

  test('excluir esconde o cartão e desfazer traz de volta', () async {
    final id = await cards.create(platinum());

    await cards.delete(id);
    expect(await listed(), isEmpty);

    await cards.restore(id);
    expect((await listed()).single.id, id);
  });

  test('final com letras não é gravado', () async {
    final draft = CreditCardDraft(
      name: 'Inter Black',
      lastFourDigits: '12ab',
      closingDay: 1,
      dueDay: 10,
      colorHex: '#ff7a00',
    );

    await expectLater(cards.create(draft), throwsArgumentError);
  });

  test('grava a variante do cartão e permite tirá-la depois', () async {
    final id = await cards.create(
      CreditCardDraft(
        name: 'Nubank',
        lastFourDigits: '4321',
        closingDay: 5,
        dueDay: 15,
        colorHex: '#3a3a3a',
        variant: CreditCardVariant.gold,
      ),
    );
    expect((await listed()).single.variant, CreditCardVariant.gold);

    await cards.update(
      id,
      CreditCardDraft(
        name: 'Nubank',
        lastFourDigits: '4321',
        closingDay: 5,
        dueDay: 15,
        colorHex: '#3a3a3a',
      ),
    );

    expect((await listed()).single.variant, isNull);
  });

  test('o banco recusa variante desconhecida', () async {
    final id = await cards.create(platinum());

    await expectLater(
      database.customStatement(
        "UPDATE cards SET variant = 'diamante' WHERE id = ?",
        [id],
      ),
      throwsA(anything),
    );
  });
}
