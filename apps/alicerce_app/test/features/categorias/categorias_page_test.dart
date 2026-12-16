import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/categorias/categorias_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_category_catalog.dart';

void main() {
  const mandatory = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#257de0',
  );
  const optional = CategoryGroup(
    id: 'g-naoobrig',
    code: 'naoobrig',
    name: 'Despesas não obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#f47230',
  );
  const neutral = CategoryGroup(
    id: 'g-neutra',
    code: 'neutra',
    name: 'Classificação neutra',
    kind: CategoryGroupKind.neutral,
    colorHex: '#9aa39e',
  );
  const groceries = Category(
    id: 'c-mercado',
    code: 'mercado',
    name: 'Mercado',
    description: 'Padaria, feira, supermercado',
    group: mandatory,
  );
  const home = Category(
    id: 'c-casa',
    code: 'casa',
    name: 'Casa',
    description: 'Água, energia, internet',
    group: mandatory,
  );
  const leisure = Category(
    id: 'c-lazer',
    code: 'lazer',
    name: 'Lazer',
    group: optional,
  );
  const statementPayment = Category(
    id: 'c-fatura',
    code: 'fatura',
    name: 'Pagamento fatura de cartão',
    group: neutral,
  );

  FakeCategoryCatalog buildCatalog() => FakeCategoryCatalog(
    groups: [mandatory, optional, neutral],
    categories: [groceries, home, leisure, statementPayment],
    subcategories: const [
      Subcategory(id: 's-agua', categoryId: 'c-casa', name: 'Água'),
    ],
    usage: const CategoryUsage(
      transactionsByCategoryId: {'c-mercado': 12, 'c-casa': 1},
      transactionsBySubcategoryId: {'s-agua': 1},
    ),
  );

  Future<void> pumpPage(
    WidgetTester tester,
    FakeCategoryCatalog catalog, {
    Size size = const Size(1440, 2000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoryRepositoryProvider.overrideWithValue(catalog),
          categoryCatalogRepositoryProvider.overrideWithValue(catalog),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: CategoriasPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  Future<void> tapMenuItem(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  group('com dados', () {
    testWidgets('mostra cada classificação com suas categorias e a contagem', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      expect(find.text('Despesas obrigatórias'), findsOneWidget);
      expect(find.text('Mercado'), findsOneWidget);
      expect(find.text('Padaria, feira, supermercado'), findsOneWidget);
      expect(find.text('12 lançamentos'), findsOneWidget);
      expect(find.text('1 subcategoria · 1 lançamento'), findsOneWidget);
      expect(find.text('Saída'), findsNWidgets(2));
      expect(find.text('Neutra (não conta)'), findsOneWidget);
    });

    testWidgets('a classificação neutra não tem o botão "Categoria"', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      expect(
        find.widgetWithText(OutlinedButton, 'Categoria'),
        findsNWidgets(2),
      );
    });

    testWidgets('cabe em janela estreita, em uma coluna', (tester) async {
      await pumpPage(tester, buildCatalog(), size: const Size(700, 2400));

      expect(find.text('Mercado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('estados', () {
    testWidgets('sem classificações, explica e oferece criar a primeira', (
      tester,
    ) async {
      await pumpPage(
        tester,
        FakeCategoryCatalog(groups: const [], categories: const []),
      );

      expect(find.textContaining('Nenhuma classificação cadastrada'), findsOne);
      expect(
        find.widgetWithText(FilledButton, 'Nova classificação'),
        findsOneWidget,
      );
    });

    testWidgets('falha ao carregar mostra o aviso e "Tentar de novo"', (
      tester,
    ) async {
      final catalog = buildCatalog()..shouldFail = true;

      await pumpPage(tester, catalog);

      expect(
        find.textContaining('Não foi possível carregar as categorias'),
        findsOneWidget,
      );
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  });

  group('categorias', () {
    Future<void> openNewCategoryForm(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(OutlinedButton, 'Categoria').first);
      await tester.pumpAndSettle();
    }

    testWidgets('cria uma categoria na classificação do botão', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openNewCategoryForm(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da categoria'),
        'Veterinário',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Descrição'),
        'Consultas e vacinas',
      );
      await tester.tap(find.byTooltip('Pet'));
      await tester.tap(find.text('Salvar categoria'));
      await tester.pumpAndSettle();

      final created = catalog.categories.last;
      expect(created.name, 'Veterinário');
      expect(created.description, 'Consultas e vacinas');
      expect(created.iconName, 'paw');
      expect(created.group.id, mandatory.id);
      expect(find.text('Veterinário'), findsOneWidget);
    });

    testWidgets('sem nome, avisa no campo e não grava', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openNewCategoryForm(tester);
      await tester.tap(find.text('Salvar categoria'));
      await tester.pumpAndSettle();

      expect(find.text('Dê um nome à categoria.'), findsOneWidget);
      expect(catalog.categories, hasLength(4));
    });

    testWidgets('nome repetido é recusado com a mensagem no campo', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      await openNewCategoryForm(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da categoria'),
        'mercado',
      );
      await tester.tap(find.text('Salvar categoria'));
      await tester.pumpAndSettle();

      expect(
        find.text('Já existe "mercado" neste lugar. Escolha outro nome.'),
        findsOneWidget,
      );
    });

    testWidgets('edita o nome tocando na linha da categoria', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await tester.tap(find.text('Lazer'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da categoria'),
        'Diversão',
      );
      await tester.tap(find.text('Salvar categoria'));
      await tester.pumpAndSettle();

      expect(find.text('Diversão'), findsOneWidget);
      expect(find.text('Lazer'), findsNothing);
    });

    testWidgets('arquiva pelo menu, e "Desfazer" devolve', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openMenu(tester, 'Mais ações de Lazer');
      await tapMenuItem(tester, 'Arquivar');

      expect(find.text('Arquivada'), findsOneWidget);
      expect(
        find.text('Lazer arquivada. Os lançamentos continuam nela.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(find.text('Arquivada'), findsNothing);
    });

    testWidgets('sobe uma categoria pelo menu', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openMenu(tester, 'Mais ações de Casa');
      await tapMenuItem(tester, 'Subir');

      expect(
        [for (final c in catalog.categories.take(2)) c.name],
        ['Casa', 'Mercado'],
      );
    });

    testWidgets('a categoria do app não pode ser arquivada nem trocada', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      await tester.tap(find.text('Pagamento fatura de cartão'));
      await tester.pumpAndSettle();

      expect(find.textContaining('O Alicerce usa esta categoria'), findsOne);
      expect(find.text('Arquivar'), findsNothing);
      expect(find.text('Classificação'), findsNothing);
    });
  });

  group('subcategorias', () {
    testWidgets('lista as da categoria dentro do painel', (tester) async {
      await pumpPage(tester, buildCatalog());

      await tester.tap(find.text('Casa'));
      await tester.pumpAndSettle();

      expect(find.text('Subcategorias'), findsOneWidget);
      expect(find.text('Água'), findsOneWidget);
    });

    testWidgets('cria uma subcategoria nova', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await tester.tap(find.text('Casa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nova subcategoria'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nome da subcategoria'),
        'Condomínio',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      expect(
        [for (final s in catalog.subcategories) s.name],
        ['Água', 'Condomínio'],
      );
      expect(find.text('Condomínio'), findsOneWidget);
    });

    testWidgets('nome repetido mantém a janela aberta com o aviso', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      await tester.tap(find.text('Casa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nova subcategoria'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nome da subcategoria'),
        'água',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Já existe "água" neste lugar. Escolha outro nome.'),
        findsOneWidget,
      );
    });

    testWidgets('categoria nova avisa que as subcategorias vêm depois', (
      tester,
    ) async {
      await pumpPage(tester, buildCatalog());

      await tester.tap(find.widgetWithText(OutlinedButton, 'Categoria').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Salve a categoria para cadastrar as subcategorias dela.'),
        findsOneWidget,
      );
    });
  });

  group('classificações', () {
    Future<void> openNewGroupForm(WidgetTester tester) async {
      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Nova classificação'),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('cria uma classificação com tipo e cor', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openNewGroupForm(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da classificação'),
        'Pets',
      );
      await tester.tap(find.byTooltip('Violeta'));
      await tester.tap(find.text('Salvar classificação'));
      await tester.pumpAndSettle();

      final created = catalog.groups.last;
      expect(created.name, 'Pets');
      expect(created.kind, CategoryGroupKind.expense);
      expect(created.colorHex, '#6a4ce2');
      expect(find.text('Pets'), findsOneWidget);
    });

    testWidgets('edita nome e cor, mas mostra o tipo como fixo', (
      tester,
    ) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await tester.tap(find.byTooltip('Editar Despesas obrigatórias'));
      await tester.pumpAndSettle();

      expect(find.textContaining('O tipo não muda depois de criado'), findsOne);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da classificação'),
        'Essenciais',
      );
      await tester.tap(find.text('Salvar classificação'));
      await tester.pumpAndSettle();

      expect(find.text('Essenciais'), findsOneWidget);
    });

    testWidgets('exclui a classificação vazia criada pela família', (
      tester,
    ) async {
      final catalog = buildCatalog();
      await catalog.createGroup(
        CategoryGroupDraft(
          name: 'Pets',
          kind: CategoryGroupKind.expense,
          colorHex: '#6a4ce2',
        ),
      );
      await pumpPage(tester, catalog);

      await openMenu(tester, 'Mais ações de Pets');
      await tapMenuItem(tester, 'Excluir');

      expect(find.text('Pets excluída.'), findsOneWidget);
      expect(catalog.groups.map((g) => g.name), isNot(contains('Pets')));

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(catalog.groups.map((g) => g.name), contains('Pets'));
    });

    testWidgets('a classificação padrão não oferece "Excluir"', (tester) async {
      await pumpPage(tester, buildCatalog());

      await openMenu(tester, 'Mais ações de Despesas obrigatórias');

      expect(find.text('Excluir'), findsNothing);
      expect(find.text('Subir'), findsOneWidget);
    });

    testWidgets('desce uma classificação pelo menu', (tester) async {
      final catalog = buildCatalog();
      await pumpPage(tester, catalog);

      await openMenu(tester, 'Mais ações de Despesas obrigatórias');
      await tapMenuItem(tester, 'Descer');

      expect(catalog.groups.map((g) => g.code), [
        'naoobrig',
        'obrig',
        'neutra',
      ]);
    });
  });
}
