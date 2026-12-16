import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftHouseholdRepository repository;
  late String householdId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(
        householdName: 'Ana, Davi e Elisa',
        holders: ['Ana', 'Davi'],
      ),
    );
    await database.delete(database.syncOutbox).go();
    repository = DriftHouseholdRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  test(
    'troca o nome da família, avisa quem observa e registra na fila',
    () async {
      final observed = expectLater(
        repository.watchName(),
        emitsInOrder(['Ana, Davi e Elisa', 'Família Borges']),
      );

      await repository.saveName('  Família Borges ');
      await observed;

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.single.entity, 'households');
      expect(outbox.single.entityId, householdId);
    },
  );

  test('recusa nome da família em branco', () async {
    expect(() => repository.saveName('   '), throwsArgumentError);
    expect(await repository.watchName().first, 'Ana, Davi e Elisa');
  });

  test('família nova começa com 6 meses de reserva', () async {
    expect(await repository.watchEmergencyMonths().first, 6);
  });

  test(
    'grava os meses, avisa quem observa e registra na sync_outbox',
    () async {
      final observed = expectLater(
        repository.watchEmergencyMonths(),
        emitsInOrder([6, 12]),
      );

      await repository.saveEmergencyMonths(12);
      await observed;

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.single.entity, 'households');
      expect(outbox.single.entityId, householdId);
    },
  );

  test('recusa meses fora de 1 a 36 sem gravar nada', () async {
    await expectLater(
      repository.saveEmergencyMonths(37),
      throwsA(isA<ArgumentError>()),
    );

    expect(await repository.watchEmergencyMonths().first, 6);
    expect(await database.select(database.syncOutbox).get(), isEmpty);
  });

  test('família nova começa sem meta de investimento mensal', () async {
    expect(await repository.watchMonthlyInvestmentGoal().first, Money.zero);
  });

  test(
    'grava a meta de investimento mensal e registra na sync_outbox',
    () async {
      final observed = expectLater(
        repository.watchMonthlyInvestmentGoal(),
        emitsInOrder([Money.zero, const Money.fromCents(150000)]),
      );

      await repository.saveMonthlyInvestmentGoal(const Money.fromCents(150000));
      await observed;

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.single.entity, 'households');
    },
  );

  test('recusa meta de investimento negativa', () async {
    await expectLater(
      repository.saveMonthlyInvestmentGoal(const Money.fromCents(-1)),
      throwsA(isA<ArgumentError>()),
    );
  });
}
