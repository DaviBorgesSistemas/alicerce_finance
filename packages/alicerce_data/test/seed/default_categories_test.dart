import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/src/db/app_database.dart';
import 'package:alicerce_data/src/seed/default_categories.dart';
import 'package:alicerce_data/src/sync/synced_writer.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    writer = await SyncedWriter.open(database);
    await writer.insert(
      database.households,
      HouseholdsCompanion.insert(
        id: 'h1',
        name: 'Ana, Davi e Elisa',
        createdAt: '',
        updatedAt: '',
      ),
    );
  });

  tearDown(() => database.close());

  Future<void> seed() => seedDefaultCategories(
    database: database,
    writer: writer,
    ids: const UuidV7Generator(),
    householdId: 'h1',
  );

  test('cria as 10 classificações e as 56 categorias padrão', () async {
    await seed();

    final groups = await database.select(database.categoryGroups).get();
    final categories = await database.select(database.categories).get();
    expect(groups, hasLength(10));
    expect(categories, hasLength(56));
    expect(groups.map((group) => group.kind).toSet(), {
      'income',
      'expense',
      'neutral',
      'invest',
    });
  });

  test('cada categoria fica na sua classificação', () async {
    await seed();

    final groups = await database.select(database.categoryGroups).get();
    final despesasObrigatorias = groups.singleWhere((g) => g.code == 'obrig');
    final alimentacao = await (database.select(
      database.categories,
    )..where((c) => c.code.equals('alimentacao'))).getSingle();

    expect(alimentacao.groupId, despesasObrigatorias.id);
    expect(alimentacao.name, 'Alimentação');
    expect(alimentacao.householdId, 'h1');
  });

  test('tudo entra na fila de sincronização', () async {
    await seed();

    final outbox = await database.select(database.syncOutbox).get();
    // 1 família + 10 classificações + 56 categorias
    expect(outbox, hasLength(67));
  });

  test('semear duas vezes a mesma família é recusado (code único)', () async {
    await seed();

    await expectLater(seed(), throwsA(anything));
    expect(await database.select(database.categories).get(), hasLength(56));
  });
}
