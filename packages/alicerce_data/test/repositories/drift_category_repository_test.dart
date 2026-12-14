import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftCategoryRepository categories;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final writer = await SyncedWriter.open(database);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    categories = DriftCategoryRepository(
      database: database,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  test('lista as categorias padrão na ordem das classificações', () async {
    final listed = await categories.watchAll().first;

    expect(listed, hasLength(56));
    expect(listed.first.name, 'Renda');
    expect(listed.first.group.kind, CategoryGroupKind.income);
    final mercado = listed.singleWhere(
      (category) => category.code == 'mercado',
    );
    expect(mercado.group.name, 'Despesas obrigatórias');
    expect(mercado.group.kind, CategoryGroupKind.expense);
  });

  test('a transferência entre contas é neutra', () async {
    final listed = await categories.watchAll().first;

    final transfer = listed.singleWhere(
      (category) => category.code == DefaultCategoryCodes.transfer,
    );
    expect(transfer.isNeutral, isTrue);
  });

  test('outra família não vê as categorias', () async {
    final otherFamily = DriftCategoryRepository(
      database: database,
      householdId: 'outra-familia',
    );
    expect(await otherFamily.watchAll().first, isEmpty);
  });
}
