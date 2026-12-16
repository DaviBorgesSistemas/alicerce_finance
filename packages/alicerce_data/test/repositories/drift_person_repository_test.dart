import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

final _today = DateTime(2026, 12, 15);

void main() {
  late AppDatabase database;
  late DriftPersonRepository repository;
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

  group('cadastro', () {
    Future<List<String>> names() async => [
      for (final person in await repository.watchAll().first) person.name,
    ];

    test('cadastra no fim da lista e registra na sync_outbox', () async {
      final id = await repository.create(
        PersonDraft(
          name: ' Beto ',
          kind: PersonKind.dependent,
          birthDate: DateTime(2018, 5, 20),
        ),
      );

      final people = await repository.watchAll().first;
      expect(people.last.id, id);
      expect(people.last.name, 'Beto');
      expect(people.last.isHolder, isFalse);
      expect(people.last.birthDate, DateTime(2018, 5, 20));
      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
        ('people', id),
      ]);
    });

    test('recusa nome repetido, sem diferenciar maiúsculas', () async {
      expect(
        () => repository.create(
          PersonDraft(name: 'ana', kind: PersonKind.holder),
        ),
        throwsArgumentError,
      );
    });

    test('edita nome e data mas não troca o tipo', () async {
      final elisa = (await repository.watchAll().first).last;

      await repository.update(
        elisa.id,
        PersonDraft(
          name: 'Elisa Maria',
          kind: PersonKind.holder,
          birthDate: DateTime(2020, 3, 9),
        ),
      );

      final updated = (await repository.watchAll().first).last;
      expect(updated.name, 'Elisa Maria');
      expect(updated.birthDate, DateTime(2020, 3, 9));
      expect(updated.kind, PersonKind.dependent);
    });

    test('editar sem mudar o nome não conta como nome repetido', () async {
      final ana = (await repository.watchAll().first).first;

      await repository.update(
        ana.id,
        PersonDraft(name: 'Ana', kind: PersonKind.holder),
      );

      expect(await names(), ['Ana', 'Davi', 'Elisa']);
    });

    test('remove a pessoa e desfaz a remoção', () async {
      final elisa = (await repository.watchAll().first).last;

      await repository.delete(elisa.id);
      expect(await names(), ['Ana', 'Davi']);

      await repository.restore(elisa.id);
      expect(await names(), ['Ana', 'Davi', 'Elisa']);
    });

    test('não remove o único titular', () async {
      final [ana, davi, _] = await repository.watchAll().first;
      await repository.delete(davi.id);

      expect(
        () => repository.delete(ana.id),
        throwsA(isA<LastHolderCannotBeRemoved>()),
      );
    });

    test('não remove quem ainda é dono de uma conta', () async {
      final ana = (await repository.watchAll().first).first;
      final writer = await SyncedWriter.open(database);
      await DriftAccountRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      ).create(
        AccountDraft(
          institution: 'Nubank',
          colorHex: '#8a05be',
          ownerPersonId: ana.id,
        ),
      );

      expect(
        () => repository.delete(ana.id),
        throwsA(
          isA<PersonInUse>().having((blocked) => blocked.usedIn, 'usedIn', [
            'contas',
          ]),
        ),
      );
    });
  });

  test('pessoa que não existe lança StateError', () {
    expect(
      () => repository.setBirthDate('nao-existe', DateTime(1988, 12, 15)),
      throwsStateError,
    );
  });
}
