import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftMonthlyGoalSplitRepository split;
  late DriftHouseholdRepository household;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    household = DriftHouseholdRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    split = DriftMonthlyGoalSplitRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await household.saveMonthlyInvestmentGoal(const Money.fromCents(150000));
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  test('sem divisão gravada, ninguém recebe nada', () async {
    expect(await split.watchShares().first, isEmpty);
  });

  test('grava a divisão e registra cada objetivo na fila', () async {
    await split.saveShares({
      InvestmentGoal.emergencyReserve: const Money.fromCents(50000),
      InvestmentGoal.longTermProjects: const Money.fromCents(70000),
    });

    expect(await split.watchShares().first, {
      InvestmentGoal.emergencyReserve: const Money.fromCents(50000),
      InvestmentGoal.longTermProjects: const Money.fromCents(70000),
    });
    final outbox = await database.select(database.syncOutbox).get();
    expect(outbox.map((entry) => entry.entity).toSet(), {
      'monthly_goal_shares',
    });
    expect(outbox, hasLength(2));
  });

  test('gravar de novo muda só o que mudou e zera o que saiu', () async {
    await split.saveShares({
      InvestmentGoal.emergencyReserve: const Money.fromCents(50000),
      InvestmentGoal.longTermProjects: const Money.fromCents(70000),
    });
    await database.delete(database.syncOutbox).go();

    await split.saveShares({
      InvestmentGoal.emergencyReserve: const Money.fromCents(50000),
      InvestmentGoal.shortTermProjects: const Money.fromCents(20000),
    });

    expect(await split.watchShares().first, {
      InvestmentGoal.emergencyReserve: const Money.fromCents(50000),
      InvestmentGoal.shortTermProjects: const Money.fromCents(20000),
    });
    // Mudaram o curto prazo (novo) e o longo prazo (voltou a zero).
    expect(await database.select(database.syncOutbox).get(), hasLength(2));
    expect(
      await database.select(database.monthlyGoalShares).get(),
      hasLength(3),
    );
  });

  test('recusa soma maior que a meta mensal e não grava nada', () async {
    await expectLater(
      split.saveShares({
        InvestmentGoal.emergencyReserve: const Money.fromCents(100000),
        InvestmentGoal.longTermProjects: const Money.fromCents(60000),
      }),
      throwsArgumentError,
    );

    expect(await database.select(database.monthlyGoalShares).get(), isEmpty);
  });

  test('o banco recusa objetivo desconhecido e valor negativo', () async {
    await expectLater(
      database.customStatement(
        'INSERT INTO monthly_goal_shares (id, household_id, goal, amount_cents, '
        "created_at, updated_at) SELECT 'x', id, 'inventado', 1, '', '' FROM households",
      ),
      throwsA(anything),
    );
    await expectLater(
      database.customStatement(
        'INSERT INTO monthly_goal_shares (id, household_id, goal, amount_cents, '
        "created_at, updated_at) SELECT 'y', id, 'reserva', -1, '', '' FROM households",
      ),
      throwsA(anything),
    );
  });
}
