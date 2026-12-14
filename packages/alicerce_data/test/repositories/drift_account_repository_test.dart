import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DateTime now;
  late DriftAccountRepository accounts;
  late String householdId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 13, 14, 5);
    final writer = await SyncedWriter.open(database, now: () => now);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    accounts = DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => now,
    );
  });

  tearDown(() => database.close());

  AccountDraft nubank({Money balance = const Money.fromCents(523450)}) =>
      AccountDraft(
        institution: 'Nubank',
        colorHex: '#8a05be',
        balance: balance,
      );

  Future<List<Account>> listed() => accounts.watchAll().first;

  test('cadastra a conta com o saldo atualizado agora', () async {
    final id = await accounts.create(nubank());

    final account = (await listed()).single;
    expect(account.id, id);
    expect(account.institution, 'Nubank');
    expect(account.initials, 'NU');
    expect(account.type, AccountType.checking);
    expect(account.balance, const Money.fromCents(523450));
    expect(account.balanceUpdatedAt, now);
  });

  test('a gravação entra na fila de sincronização', () async {
    final id = await accounts.create(nubank());

    final outbox = await database.select(database.syncOutbox).get();
    expect(
      outbox.where((entry) => entry.entity == 'accounts').single.entityId,
      id,
    );
  });

  test('editar sem mudar o saldo mantém a data de atualização', () async {
    final id = await accounts.create(nubank());
    final createdAt = now;
    now = now.add(const Duration(days: 3));

    await accounts.update(
      id,
      AccountDraft(
        institution: 'Nubank',
        nickname: 'Reserva',
        colorHex: '#8a05be',
        type: AccountType.savings,
        balance: const Money.fromCents(523450),
      ),
    );

    final account = (await listed()).single;
    expect(account.displayName, 'Nubank · Reserva');
    expect(account.type, AccountType.savings);
    expect(account.balanceUpdatedAt, createdAt);
  });

  test('editar o saldo conta como atualização do saldo', () async {
    final id = await accounts.create(nubank());
    now = now.add(const Duration(days: 3));

    await accounts.update(id, nubank(balance: const Money.fromCents(100000)));

    expect((await listed()).single.balanceUpdatedAt, now);
  });

  test('atualizar saldo grava o valor e a data', () async {
    final id = await accounts.create(nubank());
    now = now.add(const Duration(days: 40));

    await accounts.updateBalance(id, const Money.fromCents(-15000));

    final account = (await listed()).single;
    expect(account.balance, const Money.fromCents(-15000));
    expect(account.balanceUpdatedAt, now);
  });

  test('excluir esconde a conta e desfazer traz de volta', () async {
    final id = await accounts.create(nubank());

    await accounts.delete(id);
    expect(await listed(), isEmpty);

    await accounts.restore(id);
    expect((await listed()).single.id, id);
  });

  test('rascunho com problema não é gravado', () async {
    await expectLater(
      accounts.create(AccountDraft(institution: '', colorHex: '#8a05be')),
      throwsArgumentError,
    );
    expect(await listed(), isEmpty);
  });

  test('conta inexistente ou de outra família não é alterada', () async {
    await expectLater(
      accounts.updateBalance('nao-existe', Money.zero),
      throwsStateError,
    );

    final id = await accounts.create(nubank());
    final otherFamily = DriftAccountRepository(
      database: database,
      writer: await SyncedWriter.open(database),
      householdId: 'outra-familia',
    );
    await expectLater(otherFamily.delete(id), throwsStateError);
    expect(await otherFamily.watchAll().first, isEmpty);
  });
}
