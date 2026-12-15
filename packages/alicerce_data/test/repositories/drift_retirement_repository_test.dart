import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

const _instant = '2026-12-15T10:00:00.000Z';

void main() {
  late AppDatabase database;
  late DriftRetirementRepository retirement;
  late String householdId;
  late String anaId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final now = DateTime.utc(2026, 12, 15, 10);
    final writer = await SyncedWriter.open(database, now: () => now);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    anaId = (await database.select(database.people).get())
        .firstWhere((person) => person.name == 'Ana')
        .id;
    retirement = DriftRetirementRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  RetirementPlan savedPlan({int desiredIncomeCents = 1200000}) =>
      RetirementPlan(
        retireAge: 62,
        lifeExpectancy: 90,
        desiredIncome: Money.fromCents(desiredIncomeCents),
        otherIncome: const Money.fromCents(200000),
        monthlyContribution: const Money.fromCents(150000),
        realRateBp: 350,
        referencePersonId: anaId,
      );

  test('família sem meta salva recebe o plano padrão', () async {
    expect(await retirement.watchPlan().first, RetirementPlan.defaults);
  });

  test('salva a meta e devolve o que foi gravado', () async {
    await retirement.save(savedPlan());

    expect(await retirement.watchPlan().first, savedPlan());
  });

  test('salvar de novo atualiza a mesma linha, sem criar outra', () async {
    await retirement.save(savedPlan());

    await retirement.save(savedPlan(desiredIncomeCents: 1500000));

    expect(await database.select(database.retirementPlans).get(), hasLength(1));
    expect(
      (await retirement.watchPlan().first).desiredIncome,
      const Money.fromCents(1500000),
    );
  });

  test('cada gravação entra na fila de sincronização', () async {
    await retirement.save(savedPlan());
    await retirement.save(savedPlan(desiredIncomeCents: 1500000));

    final outbox = await database.select(database.syncOutbox).get();
    expect(outbox.map((entry) => entry.entity).toSet(), {'retirement_plans'});
    // A fila guarda uma entrada por linha, mesmo com duas gravações.
    expect(outbox, hasLength(1));
  });

  test('recusa plano com problemas', () {
    final plan = savedPlan().copyWith(retireAge: 95, lifeExpectancy: 90);

    expect(() => retirement.save(plan), throwsArgumentError);
  });

  test('pessoa de referência que não existe lança StateError', () {
    final plan = savedPlan().copyWith(referencePersonId: 'nao-existe');

    expect(() => retirement.save(plan), throwsStateError);
  });

  test(
    'o banco recusa expectativa de vida menor que a idade de aposentar',
    () async {
      await expectLater(
        database.customStatement(
          'INSERT INTO retirement_plans (id, household_id, retire_age, '
          'life_expectancy, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
          ['x', householdId, 70, 60, _instant, _instant],
        ),
        throwsA(anything),
      );
    },
  );
}
