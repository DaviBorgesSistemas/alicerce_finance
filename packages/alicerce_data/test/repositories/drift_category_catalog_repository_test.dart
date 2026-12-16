import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftCategoryCatalogRepository catalog;
  late DriftCategoryRepository categoryReader;
  late DriftTransactionRepository transactions;
  late String accountId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final now = DateTime.utc(2026, 12, 16, 9);
    final writer = await SyncedWriter.open(database, now: () => now);
    final householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    catalog = DriftCategoryCatalogRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => now,
    );
    categoryReader = DriftCategoryRepository(
      database: database,
      householdId: householdId,
    );
    transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    accountId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    ).create(AccountDraft(institution: 'Nubank', colorHex: '#8a05be'));
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  Future<List<CategoryGroup>> groups() => catalog.watchGroups().first;
  Future<List<Category>> categories() => categoryReader.watchAll().first;

  Future<Category> categoryByCode(String code) async =>
      (await categories()).firstWhere((category) => category.code == code);

  Future<CategoryGroup> groupByCode(String code) async =>
      (await groups()).firstWhere((group) => group.code == code);

  CategoryGroupDraft petsGroup({String name = 'Pets'}) => CategoryGroupDraft(
    name: name,
    kind: CategoryGroupKind.expense,
    colorHex: '#6a4ce2',
  );

  group('classificações', () {
    test('as padrão vêm primeiro, e a nova entra no fim', () async {
      await catalog.createGroup(petsGroup());

      final names = [for (final group in await groups()) group.name];

      expect(names.first, 'Renda');
      expect(names.last, 'Pets');
    });

    test(
      'a nova não tem código, guarda tipo e cor e vai para a fila',
      () async {
        final id = await catalog.createGroup(petsGroup());

        final created = (await groups()).firstWhere((group) => group.id == id);
        expect(created.code, isNull);
        expect(created.isDefault, isFalse);
        expect(created.kind, CategoryGroupKind.expense);
        expect(created.colorHex, '#6a4ce2');
        final outbox = await database.select(database.syncOutbox).get();
        expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
          ('category_groups', id),
        ]);
      },
    );

    test(
      'nome repetido é recusado, sem diferenciar acento e maiúsculas',
      () async {
        await catalog.createGroup(petsGroup());

        expect(
          catalog.createGroup(petsGroup(name: 'PETS')),
          throwsA(isA<NameAlreadyUsed>()),
        );
        expect(
          catalog.createGroup(petsGroup(name: 'despesas obrigatorias')),
          throwsA(isA<NameAlreadyUsed>()),
        );
      },
    );

    test('rascunho com problema é recusado', () {
      expect(
        () => catalog.createGroup(petsGroup(name: ' ')),
        throwsArgumentError,
      );
    });

    test('edita nome e cor, mas não o tipo', () async {
      final id = await catalog.createGroup(petsGroup());

      await catalog.updateGroup(
        id,
        CategoryGroupDraft(
          name: 'Animais',
          kind: CategoryGroupKind.income,
          colorHex: '#ec4647',
        ),
      );

      final edited = (await groups()).firstWhere((group) => group.id == id);
      expect(edited.name, 'Animais');
      expect(edited.colorHex, '#ec4647');
      expect(edited.kind, CategoryGroupKind.expense);
    });

    test('a padrão pode ser renomeada e continua com o código', () async {
      final mandatory = await groupByCode('obrig');

      await catalog.updateGroup(
        mandatory.id,
        CategoryGroupDraft(
          name: 'Essenciais',
          kind: mandatory.kind,
          colorHex: mandatory.colorHex,
        ),
      );

      final renamed = await groupByCode('obrig');
      expect(renamed.name, 'Essenciais');
    });

    test('sobe e desce na lista', () async {
      final mandatory = await groupByCode('obrig');

      await catalog.moveGroup(mandatory.id, MoveDirection.up);
      var codes = [for (final group in await groups()) group.code];
      expect(codes.take(2), ['obrig', 'renda']);

      await catalog.moveGroup(mandatory.id, MoveDirection.down);
      codes = [for (final group in await groups()) group.code];
      expect(codes.take(2), ['renda', 'obrig']);
    });

    test('a primeira não sobe e a última não desce', () async {
      final first = (await groups()).first;
      final last = (await groups()).last;

      await catalog.moveGroup(first.id, MoveDirection.up);
      await catalog.moveGroup(last.id, MoveDirection.down);

      expect((await groups()).first.id, first.id);
      expect((await groups()).last.id, last.id);
    });

    test('exclui a classificação vazia e o desfazer devolve', () async {
      final id = await catalog.createGroup(petsGroup());

      await catalog.deleteGroup(id);
      expect((await groups()).any((group) => group.id == id), isFalse);

      await catalog.restoreGroup(id);
      expect((await groups()).any((group) => group.id == id), isTrue);
    });

    test('a padrão não pode ser excluída', () async {
      final mandatory = await groupByCode('obrig');

      expect(
        catalog.deleteGroup(mandatory.id),
        throwsA(isA<GroupCannotBeDeleted>()),
      );
    });

    test('a que ainda tem categoria não pode ser excluída', () async {
      final id = await catalog.createGroup(petsGroup());
      await catalog.createCategory(CategoryDraft(name: 'Ração', groupId: id));

      expect(catalog.deleteGroup(id), throwsA(isA<GroupCannotBeDeleted>()));
    });
  });

  group('categorias', () {
    test(
      'a nova entra no fim da classificação, com descrição e ícone',
      () async {
        final mandatory = await groupByCode('obrig');

        final id = await catalog.createCategory(
          CategoryDraft(
            name: 'Veterinário',
            groupId: mandatory.id,
            description: 'Consultas e vacinas',
            iconName: 'paw',
          ),
        );

        final all = await categories();
        final created = all.firstWhere((category) => category.id == id);
        expect(created.description, 'Consultas e vacinas');
        expect(created.iconName, 'paw');
        expect(created.code, isNull);
        expect(created.isArchived, isFalse);
        final ofGroup = all.where((c) => c.group.id == mandatory.id).toList();
        expect(ofGroup.last.id, id);
      },
    );

    test('nome repetido em qualquer classificação é recusado', () async {
      final optional = await groupByCode('naoobrig');

      expect(
        catalog.createCategory(
          CategoryDraft(name: 'mercado', groupId: optional.id),
        ),
        throwsA(isA<NameAlreadyUsed>()),
      );
    });

    test('não cria categoria na classificação neutra', () async {
      final neutral = await groupByCode('neutra');

      expect(
        catalog.createCategory(
          CategoryDraft(name: 'Troca', groupId: neutral.id),
        ),
        throwsA(isA<GroupDoesNotAcceptCategories>()),
      );
    });

    test('edita nome, descrição e ícone mantendo o código', () async {
      final mercado = await categoryByCode('mercado');

      await catalog.updateCategory(
        mercado.id,
        CategoryDraft(
          name: 'Supermercado',
          groupId: mercado.group.id,
          description: 'Feira e padaria',
          iconName: 'cart',
        ),
      );

      final edited = await categoryByCode('mercado');
      expect(edited.name, 'Supermercado');
      expect(edited.description, 'Feira e padaria');
      expect(edited.iconName, 'cart');
    });

    test('trocar de classificação leva os lançamentos junto', () async {
      final mercado = await categoryByCode('mercado');
      final optional = await groupByCode('naoobrig');
      await transactions.create(
        TransactionDraft(
          direction: TransactionDirection.expense,
          amount: const Money.fromCents(4799),
          date: DateTime(2026, 12, 10),
          means: AccountMeans(accountId),
          merchant: 'Padaria Pão Quente',
          categoryId: mercado.id,
        ),
      );

      await catalog.updateCategory(
        mercado.id,
        CategoryDraft(name: mercado.name, groupId: optional.id),
      );

      final moved = await categoryByCode('mercado');
      expect(moved.group.id, optional.id);
      final usage = await catalog.watchUsage().first;
      expect(usage.transactionsOfCategory(mercado.id), 1);
    });

    test('a categoria que o app usa não muda de classificação', () async {
      final transfer = await categoryByCode('transf');
      final optional = await groupByCode('naoobrig');

      expect(
        catalog.updateCategory(
          transfer.id,
          CategoryDraft(name: transfer.name, groupId: optional.id),
        ),
        throwsA(isA<CategoryManagedByApp>()),
      );
    });

    test('a categoria que o app usa também não é arquivada', () async {
      final statement = await categoryByCode('fatura');

      expect(
        catalog.setCategoryArchived(statement.id, isArchived: true),
        throwsA(isA<CategoryManagedByApp>()),
      );
    });

    test('arquiva e desarquiva, sem perder os lançamentos', () async {
      final mercado = await categoryByCode('mercado');

      await catalog.setCategoryArchived(mercado.id, isArchived: true);
      expect((await categoryByCode('mercado')).isArchived, isTrue);

      await catalog.setCategoryArchived(mercado.id, isArchived: false);
      expect((await categoryByCode('mercado')).isArchived, isFalse);
    });

    test('sobe e desce dentro da classificação, sem sair dela', () async {
      final mandatory = await groupByCode('obrig');
      List<String?> codesOfGroup(List<Category> all) => [
        for (final category in all)
          if (category.group.id == mandatory.id) category.code,
      ];
      final before = codesOfGroup(await categories());

      await catalog.moveCategory(
        (await categoryByCode(before[1]!)).id,
        MoveDirection.up,
      );

      final after = codesOfGroup(await categories());
      expect(after.take(2), [before[1], before[0]]);
      expect(after.skip(2), before.skip(2));
    });

    test('cada gravação entra na fila de sincronização', () async {
      final mercado = await categoryByCode('mercado');

      await catalog.setCategoryArchived(mercado.id, isArchived: true);

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => entry.entityId), [mercado.id]);
    });

    test('conta os lançamentos de cada categoria', () async {
      final mercado = await categoryByCode('mercado');
      for (final day in [3, 9]) {
        await transactions.create(
          TransactionDraft(
            direction: TransactionDirection.expense,
            amount: const Money.fromCents(1000),
            date: DateTime(2026, 12, day),
            means: AccountMeans(accountId),
            merchant: 'Padaria Pão Quente',
            categoryId: mercado.id,
          ),
        );
      }

      final usage = await catalog.watchUsage().first;

      expect(usage.transactionsOfCategory(mercado.id), 2);
      expect(usage.transactionsOfCategory('outra'), 0);
    });
  });

  group('subcategorias', () {
    late Category casa;

    setUp(() async => casa = await categoryByCode('casa'));

    Future<List<Subcategory>> subcategories() =>
        catalog.watchSubcategories().first;

    test('cria no fim da categoria', () async {
      final waterId = await catalog.createSubcategory(
        casa.id,
        SubcategoryDraft(name: 'Água'),
      );
      await catalog.createSubcategory(casa.id, SubcategoryDraft(name: 'Luz'));

      final all = await subcategories();

      expect([for (final s in all) s.name], ['Água', 'Luz']);
      expect(all.first.id, waterId);
      expect(all.first.categoryId, casa.id);
      expect(all.first.isArchived, isFalse);
    });

    test('nome repetido na mesma categoria é recusado, em outra não', () async {
      await catalog.createSubcategory(casa.id, SubcategoryDraft(name: 'Água'));
      final mercado = await categoryByCode('mercado');

      expect(
        catalog.createSubcategory(casa.id, SubcategoryDraft(name: 'água')),
        throwsA(isA<NameAlreadyUsed>()),
      );
      await catalog.createSubcategory(
        mercado.id,
        SubcategoryDraft(name: 'Água'),
      );
    });

    test('renomeia, arquiva e reordena', () async {
      final waterId = await catalog.createSubcategory(
        casa.id,
        SubcategoryDraft(name: 'Água'),
      );
      final lightId = await catalog.createSubcategory(
        casa.id,
        SubcategoryDraft(name: 'Luz'),
      );

      await catalog.renameSubcategory(
        lightId,
        SubcategoryDraft(name: 'Energia'),
      );
      await catalog.setSubcategoryArchived(waterId, isArchived: true);
      await catalog.moveSubcategory(lightId, MoveDirection.up);

      final all = await subcategories();
      expect([for (final s in all) s.name], ['Energia', 'Água']);
      expect(all.last.isArchived, isTrue);
    });

    test('conta os lançamentos de cada subcategoria', () async {
      final waterId = await catalog.createSubcategory(
        casa.id,
        SubcategoryDraft(name: 'Água'),
      );
      await transactions.create(
        TransactionDraft(
          direction: TransactionDirection.expense,
          amount: const Money.fromCents(8990),
          date: DateTime(2026, 12, 5),
          means: AccountMeans(accountId),
          merchant: 'Padaria Pão Quente',
          categoryId: casa.id,
          subcategoryId: waterId,
        ),
      );

      final usage = await catalog.watchUsage().first;

      expect(usage.transactionsOfSubcategory(waterId), 1);
      expect(usage.transactionsOfCategory(casa.id), 1);
    });
  });
}
