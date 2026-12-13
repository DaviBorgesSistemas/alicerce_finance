import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    writer = await SyncedWriter.open(database);
  });

  tearDown(() => database.close());

  Future<String> create(FamilyDraft draft) => createFamily(
    database: database,
    writer: writer,
    ids: const UuidV7Generator(),
    draft: draft,
  );

  test('cria família, titulares, dependentes e categorias padrão', () async {
    final householdId = await create(
      FamilyDraft(
        householdName: 'Ana, Davi e Elisa',
        holders: ['Ana', 'Davi'],
        dependents: ['Elisa'],
      ),
    );

    final household = await findHousehold(database);
    expect(household?.id, householdId);
    expect(household?.name, 'Ana, Davi e Elisa');

    final people = await (database.select(
      database.people,
    )..orderBy([(p) => OrderingTerm(expression: p.sortOrder)])).get();
    expect(people.map((p) => (p.name, p.kind)), [
      ('Ana', 'titular'),
      ('Davi', 'titular'),
      ('Elisa', 'dependente'),
    ]);
    expect(await database.select(database.categories).get(), hasLength(56));
  });

  test('sem família ainda, findHousehold devolve null', () async {
    expect(await findHousehold(database), isNull);
  });

  test('rascunho com problemas não grava nada', () async {
    await expectLater(
      create(FamilyDraft(householdName: '', holders: [])),
      throwsArgumentError,
    );

    expect(await database.select(database.households).get(), isEmpty);
  });
}
