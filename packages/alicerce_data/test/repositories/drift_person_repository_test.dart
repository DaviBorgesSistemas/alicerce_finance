import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

final _today = DateTime(2026, 12, 15);

void main() {
  late AppDatabase database;
  late DriftPersonRepository repository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(
        householdName: 'Ana, Davi e Elisa',
        holders: ['Ana', 'Davi'],
        dependents: ['Elisa'],
      ),
    );
    repository = DriftPersonRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => _today,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  test('lista titulares e dependentes na ordem do cadastro', () async {
    final people = await repository.watchAll().first;

    expect(
      [for (final person in people) person.name],
      ['Ana', 'Davi', 'Elisa'],
    );
    expect([for (final person in people) person.isHolder], [true, true, false]);
  });

  test('a pessoa começa sem data de nascimento', () async {
    final people = await repository.watchAll().first;

    expect(people.every((person) => person.birthDate == null), isTrue);
  });

  test(
    'grava a data de nascimento e registra na fila de sincronização',
    () async {
      final ana = (await repository.watchAll().first).first;

      await repository.setBirthDate(ana.id, DateTime(1988, 12, 15));

      final updated = (await repository.watchAll().first).first;
      expect(updated.birthDate, DateTime(1988, 12, 15));
      expect(updated.ageOn(_today), 38);
      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
        ('people', ana.id),
      ]);
    },
  );

  test('apagar a data de nascimento volta a idade para desconhecida', () async {
    final ana = (await repository.watchAll().first).first;
    await repository.setBirthDate(ana.id, DateTime(1988, 12, 15));

    await repository.setBirthDate(ana.id, null);

    expect((await repository.watchAll().first).first.birthDate, isNull);
  });

  test('recusa data no futuro', () async {
    final ana = (await repository.watchAll().first).first;

    expect(
      () => repository.setBirthDate(ana.id, DateTime(2027, 1, 1)),
      throwsArgumentError,
    );
  });

  test('pessoa que não existe lança StateError', () {
    expect(
      () => repository.setBirthDate('nao-existe', DateTime(1988, 12, 15)),
      throwsStateError,
    );
  });
}
