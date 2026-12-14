import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late DriftCategorizationRuleRepository rules;
  late String householdId;
  late List<String> categoryIds;
  const padaria = SimilarityKey(
    field: MatchField.merchant,
    pattern: 'padaria pao quente',
  );

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    writer = await SyncedWriter.open(database);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    categoryIds = [
      for (final category in await DriftCategoryRepository(
        database: database,
        householdId: householdId,
      ).watchAll().first)
        category.id,
    ];
    rules = DriftCategorizationRuleRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
  });

  tearDown(() => database.close());

  Future<List<Map<String, Object?>>> storedRules() async {
    final rows = await database
        .customSelect(
          'SELECT match_field, match_type, pattern, category_id '
          'FROM categorization_rules WHERE deleted_at IS NULL',
        )
        .get();
    return [for (final row in rows) row.data];
  }

  test('guarda a regra com o texto normalizado e a categoria', () async {
    await rules.remember(padaria, categoryIds.first);

    expect(await storedRules(), [
      {
        'match_field': 'merchant',
        'match_type': 'exact',
        'pattern': 'padaria pao quente',
        'category_id': categoryIds.first,
      },
    ]);
  });

  test('a gravação entra na fila de sincronização', () async {
    await rules.remember(padaria, categoryIds.first);

    final queued = await database
        .customSelect(
          'SELECT COUNT(*) AS total FROM sync_outbox WHERE entity = ?1',
          variables: [Variable('categorization_rules')],
        )
        .getSingle();
    expect(queued.read<int>('total'), 1);
  });

  test(
    'lembrar de novo a mesma chave troca a categoria, sem duplicar',
    () async {
      await rules.remember(padaria, categoryIds[0]);
      await rules.remember(padaria, categoryIds[1]);

      final stored = await storedRules();
      expect(stored, hasLength(1));
      expect(stored.single['category_id'], categoryIds[1]);
    },
  );

  test('categoria que não existe é recusada', () async {
    await expectLater(rules.remember(padaria, 'nao-existe'), throwsStateError);
    expect(await storedRules(), isEmpty);
  });
}
