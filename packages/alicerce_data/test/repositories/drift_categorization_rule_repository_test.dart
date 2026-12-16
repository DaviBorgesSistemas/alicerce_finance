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

  CategorizationRuleDraft draft(
    String text, {
    MatchType matchType = MatchType.contains,
    String? categoryId,
  }) => CategorizationRuleDraft(
    text: text,
    matchType: matchType,
    categoryId: categoryId ?? categoryIds.first,
  );

  group('regras escritas pela família', () {
    test(
      'criar guarda o tipo e o texto normalizado, e a lista as mostra',
      () async {
        await rules.create(
          draft('  iFood  Pedido ', matchType: MatchType.startsWith),
        );

        final [rule] = await rules.watchAll().first;
        expect(rule.matchType, MatchType.startsWith);
        expect(rule.pattern, 'ifood pedido');
        expect(rule.categoryId, categoryIds.first);
      },
    );

    test('criar entra na fila de sincronização', () async {
      await rules.create(draft('ifood'));

      final queued = await database
          .customSelect(
            'SELECT COUNT(*) AS total FROM sync_outbox WHERE entity = ?1',
            variables: [Variable('categorization_rules')],
          )
          .getSingle();
      expect(queued.read<int>('total'), 1);
    });

    test(
      'a mesma regra duas vezes é recusada, mas o tipo diferente passa',
      () async {
        await rules.create(draft('ifood'));

        await expectLater(
          rules.create(draft('IFOOD')),
          throwsA(isA<RuleAlreadyExists>()),
        );
        await rules.create(draft('ifood', matchType: MatchType.exact));
        expect(await rules.watchAll().first, hasLength(2));
      },
    );

    test(
      'uma regra lembrada pelo "Aplicar aos semelhantes" também conta como repetida',
      () async {
        await rules.remember(padaria, categoryIds.first);

        await expectLater(
          rules.create(draft('padaria pao quente', matchType: MatchType.exact)),
          throwsA(isA<RuleAlreadyExists>()),
        );
      },
    );

    test('editar troca texto, tipo e categoria', () async {
      await rules.create(draft('ifood'));
      final [created] = await rules.watchAll().first;

      await rules.update(
        created.id,
        draft('uber', matchType: MatchType.exact, categoryId: categoryIds[1]),
      );

      final [edited] = await rules.watchAll().first;
      expect(edited.id, created.id);
      expect(edited.matchType, MatchType.exact);
      expect(edited.pattern, 'uber');
      expect(edited.categoryId, categoryIds[1]);
    });

    test('editar sem mudar o texto não conta como repetida', () async {
      await rules.create(draft('ifood'));
      final [created] = await rules.watchAll().first;

      await rules.update(
        created.id,
        draft('ifood', categoryId: categoryIds[1]),
      );

      final [edited] = await rules.watchAll().first;
      expect(edited.categoryId, categoryIds[1]);
    });

    test('editar para o texto de outra regra é recusado', () async {
      await rules.create(draft('ifood'));
      await rules.create(draft('uber'));
      final uber = (await rules.watchAll().first).firstWhere(
        (rule) => rule.pattern == 'uber',
      );

      await expectLater(
        rules.update(uber.id, draft('ifood')),
        throwsA(isA<RuleAlreadyExists>()),
      );
    });

    test('rascunho inválido e categoria inexistente são recusados', () async {
      await expectLater(rules.create(draft('ab')), throwsArgumentError);
      await expectLater(
        rules.create(draft('ifood', categoryId: 'nao-existe')),
        throwsStateError,
      );
      expect(await rules.watchAll().first, isEmpty);
    });

    test('excluir tira da lista e desfazer traz de volta', () async {
      await rules.create(draft('ifood'));
      final [created] = await rules.watchAll().first;

      await rules.delete(created.id);
      expect(await rules.watchAll().first, isEmpty);

      await rules.restore(created.id);
      expect(await rules.watchAll().first, hasLength(1));
    });

    test(
      'desfazer a exclusão é recusado se já existe outra regra igual',
      () async {
        await rules.create(draft('ifood'));
        final [created] = await rules.watchAll().first;
        await rules.delete(created.id);
        await rules.create(draft('ifood'));

        await expectLater(
          rules.restore(created.id),
          throwsA(isA<RuleAlreadyExists>()),
        );
      },
    );
  });
}
