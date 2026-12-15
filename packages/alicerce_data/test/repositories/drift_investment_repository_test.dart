import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DateTime now;
  late DriftInvestmentRepository investments;
  late String householdId;
  late String brokerageId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 15, 10);
    final writer = await SyncedWriter.open(database, now: () => now);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    brokerageId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => now,
    ).create(AccountDraft(institution: 'XP', colorHex: '#111111'));
    investments = DriftInvestmentRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => now,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  InvestmentDraft tesouro({
    int balanceCents = 1000000,
    InvestmentGoal goal = InvestmentGoal.unallocated,
  }) => InvestmentDraft(
    accountId: brokerageId,
    product: 'Tesouro Selic 2031',
    assetClass: AssetClass.treasuryBond,
    goal: goal,
    balance: Money.fromCents(balanceCents),
  );

  Future<List<Investment>> listed() => investments.watchAll().first;
  Future<List<InvestmentBalance>> history() =>
      investments.watchBalanceHistory().first;

  test('cadastra o ativo e abre o histórico com o saldo de hoje', () async {
    final id = await investments.create(tesouro());

    final investment = (await listed()).single;
    expect(investment.id, id);
    expect(investment.product, 'Tesouro Selic 2031');
    expect(investment.assetClass, AssetClass.treasuryBond);
    expect(investment.balance, const Money.fromCents(1000000));
    expect(investment.balanceUpdatedAt, now);
    final point = (await history()).single;
    expect(point.investmentId, id);
    expect(point.date, DateTime(2026, 12, 15));
    expect(point.balance, const Money.fromCents(1000000));
  });

  test('a gravação entra na fila de sincronização', () async {
    final id = await investments.create(tesouro());

    final outbox = await database.select(database.syncOutbox).get();
    expect(
      outbox.map((entry) => (entry.entity, entry.entityId)),
      containsAll([('investments', id)]),
    );
    expect(
      outbox.map((entry) => entry.entity),
      contains('investment_balances'),
    );
  });

  test('recusa instituição que não existe', () async {
    final draft = InvestmentDraft(accountId: 'nao-existe', product: 'CDB');

    expect(() => investments.create(draft), throwsStateError);
  });

  test('editar o saldo no mesmo dia troca o ponto do histórico', () async {
    final id = await investments.create(tesouro());

    await investments.update(id, tesouro(balanceCents: 1050000));

    expect((await history()).single.balance, const Money.fromCents(1050000));
  });

  test('editar o saldo em outro dia soma um ponto ao histórico', () async {
    final id = await investments.create(tesouro());
    now = DateTime.utc(2026, 12, 20, 10);

    await investments.update(id, tesouro(balanceCents: 1050000));

    expect((await history()).map((point) => point.balance.cents), [
      1000000,
      1050000,
    ]);
    expect((await listed()).single.balanceUpdatedAt, now);
  });

  test('editar sem mudar o saldo não mexe no histórico nem na data', () async {
    final id = await investments.create(tesouro());
    now = DateTime.utc(2026, 12, 20, 10);

    await investments.update(
      id,
      tesouro(goal: InvestmentGoal.emergencyReserve),
    );

    expect(await history(), hasLength(1));
    final investment = (await listed()).single;
    expect(investment.goal, InvestmentGoal.emergencyReserve);
    expect(investment.balanceUpdatedAt, DateTime.utc(2026, 12, 15, 10));
  });

  test('troca só o objetivo', () async {
    final id = await investments.create(tesouro());

    await investments.changeGoal(id, InvestmentGoal.longTermProjects);

    expect((await listed()).single.goal, InvestmentGoal.longTermProjects);
    expect((await listed()).single.balance, const Money.fromCents(1000000));
  });

  test('aporte com conta escolhida soma ao saldo e lança no extrato', () async {
    final id = await investments.create(tesouro());

    await investments.registerMovement(
      id,
      InvestmentMovement(
        kind: MovementKind.contribution,
        amount: const Money.fromCents(250000),
        date: DateTime(2026, 12, 14),
        ledgerAccountId: brokerageId,
      ),
    );

    expect((await listed()).single.balance, const Money.fromCents(1250000));
    final entry = await database.select(database.transactions).getSingle();
    expect(entry.amountCents, -250000);
    expect(entry.date, '2026-12-14');
    expect(entry.description, 'Aplicação · Tesouro Selic 2031');
    expect(entry.accountId, brokerageId);
    expect(await _categoryCode(database, entry.categoryId), 'aplicacao');
  });

  test(
    'resgate entra no extrato como entrada na categoria de resgate',
    () async {
      final id = await investments.create(tesouro());

      await investments.registerMovement(
        id,
        InvestmentMovement(
          kind: MovementKind.withdrawal,
          amount: const Money.fromCents(400000),
          date: DateTime(2026, 12, 15),
          ledgerAccountId: brokerageId,
        ),
      );

      expect((await listed()).single.balance, const Money.fromCents(600000));
      final entry = await database.select(database.transactions).getSingle();
      expect(entry.amountCents, 400000);
      expect(await _categoryCode(database, entry.categoryId), 'resgate');
    },
  );

  test('movimento sem conta escolhida não cria lançamento', () async {
    final id = await investments.create(tesouro());

    await investments.registerMovement(
      id,
      InvestmentMovement(
        kind: MovementKind.contribution,
        amount: const Money.fromCents(100000),
        date: DateTime(2026, 12, 15),
      ),
    );

    expect(await database.select(database.transactions).get(), isEmpty);
  });

  test('atualizar o rendimento só informa o novo saldo', () async {
    final id = await investments.create(tesouro());
    now = DateTime.utc(2027, 1, 15, 10);

    await investments.registerMovement(
      id,
      InvestmentMovement(
        kind: MovementKind.balanceUpdate,
        amount: const Money.fromCents(1008000),
        date: DateTime(2027, 1, 15),
        ledgerAccountId: brokerageId,
      ),
    );

    expect((await listed()).single.balance, const Money.fromCents(1008000));
    expect(await database.select(database.transactions).get(), isEmpty);
    expect(await history(), hasLength(2));
  });

  test('resgate maior que o saldo não grava nada', () async {
    final id = await investments.create(tesouro());

    final attempt = investments.registerMovement(
      id,
      InvestmentMovement(
        kind: MovementKind.withdrawal,
        amount: const Money.fromCents(1000001),
        date: DateTime(2026, 12, 15),
        ledgerAccountId: brokerageId,
      ),
    );

    await expectLater(attempt, throwsArgumentError);
    expect((await listed()).single.balance, const Money.fromCents(1000000));
    expect(await database.select(database.transactions).get(), isEmpty);
  });

  test('se o lançamento falha, o saldo do ativo também não muda', () async {
    final id = await investments.create(tesouro());

    final attempt = investments.registerMovement(
      id,
      InvestmentMovement(
        kind: MovementKind.contribution,
        amount: const Money.fromCents(100000),
        date: DateTime(2026, 12, 15),
        ledgerAccountId: 'conta-que-nao-existe',
      ),
    );

    await expectLater(attempt, throwsStateError);
    expect((await listed()).single.balance, const Money.fromCents(1000000));
    expect(await history(), hasLength(1));
  });

  test(
    'excluir some da carteira e do histórico; desfazer traz de volta',
    () async {
      final id = await investments.create(tesouro());

      await investments.delete(id);
      expect(await listed(), isEmpty);
      expect(await history(), isEmpty);

      await investments.restore(id);
      expect(await listed(), hasLength(1));
      expect(await history(), hasLength(1));
    },
  );
}

Future<String?> _categoryCode(AppDatabase database, String? categoryId) async {
  final category = await (database.select(
    database.categories,
  )..where((row) => row.id.equals(categoryId!))).getSingle();
  return category.code;
}
