import 'package:alicerce_data/src/db/app_database.dart';
import 'package:alicerce_data/src/sync/synced_writer.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DateTime now;
  late SyncedWriter writer;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 13, 14, 5);
    writer = await SyncedWriter.open(database, now: () => now);
  });

  tearDown(() => database.close());

  HouseholdsCompanion familia([String id = 'h1']) => HouseholdsCompanion.insert(
    id: id,
    name: 'Ana, Davi e Elisa',
    createdAt: 'ignorado',
    updatedAt: 'ignorado',
  );

  Future<Household> readHousehold(String id) => (database.select(
    database.households,
  )..where((h) => h.id.equals(id))).getSingle();

  Future<List<OutboxEntry>> outbox() =>
      database.select(database.syncOutbox).get();

  test(
    'insert preenche os instantes pelo relógio e registra na fila',
    () async {
      await writer.insert(database.households, familia());

      final household = await readHousehold('h1');
      expect(household.createdAt, '2026-12-13T14:05:00.000Z');
      expect(household.updatedAt, '2026-12-13T14:05:00.000Z');
      expect((await outbox()).single.entity, 'households');
      expect((await outbox()).single.entityId, 'h1');
    },
  );

  test('update muda updated_at e não duplica a entrada na fila', () async {
    await writer.insert(database.households, familia());
    now = now.add(const Duration(minutes: 3));

    await writer.update(
      database.households,
      'h1',
      const HouseholdsCompanion(emergencyMonths: Value(8)),
    );

    final household = await readHousehold('h1');
    expect(household.emergencyMonths, 8);
    expect(household.createdAt, '2026-12-13T14:05:00.000Z');
    expect(household.updatedAt, '2026-12-13T14:08:00.000Z');
    final entries = await outbox();
    expect(entries, hasLength(1));
    expect(entries.single.updatedAt, '2026-12-13T14:08:00.000Z');
  });

  test('softDelete marca deleted_at e mantém a linha', () async {
    await writer.insert(database.households, familia());

    await writer.softDelete(database.households, 'h1');

    final household = await readHousehold('h1');
    expect(household.deletedAt, isNotNull);
    expect(household.updatedAt, household.deletedAt);
  });

  test(
    'gravações no mesmo milissegundo recebem instantes diferentes',
    () async {
      await writer.insert(database.households, familia('h1'));
      await writer.insert(database.households, familia('h2'));

      final first = await readHousehold('h1');
      final second = await readHousehold('h2');
      expect(second.updatedAt.compareTo(first.updatedAt), greaterThan(0));
    },
  );

  test('ao abrir, o relógio fica depois do maior updated_at gravado', () async {
    now = DateTime.utc(2027, 1, 1);
    await writer.insert(database.households, familia('h1'));

    // Computador com o relógio um mês atrasado abre o mesmo banco.
    final delayed = await SyncedWriter.open(
      database,
      now: () => DateTime.utc(2026, 12, 1),
    );
    await delayed.insert(database.households, familia('h2'));

    expect((await readHousehold('h2')).updatedAt, '2027-01-01T00:00:00.001Z');
  });

  test('se a gravação falhar, nada vai para a fila', () async {
    await writer.insert(database.households, familia());

    await expectLater(
      writer.insert(database.households, familia()), // id repetido
      throwsA(anything),
    );

    expect(await outbox(), hasLength(1));
  });

  test('update de linha inexistente é erro', () async {
    expect(
      writer.update(
        database.households,
        'nao-existe',
        const HouseholdsCompanion(name: Value('x')),
      ),
      throwsStateError,
    );
  });

  test('tabelas locais não passam pelo escritor', () async {
    expect(
      writer.insert(
        database.settings,
        SettingsCompanion.insert(key: 'tema', value: '"claro"', updatedAt: 'x'),
      ),
      throwsArgumentError,
    );
  });
}
