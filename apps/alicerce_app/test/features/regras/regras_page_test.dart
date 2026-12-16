import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/regras/regras_page.dart';
import 'package:alicerce_app/ui/category_field.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../categorias/fake_category_catalog.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';

void main() {
  const mandatory = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#257de0',
  );
  const groceries = Category(
    id: 'c-mercado',
    code: 'mercado',
    name: 'Mercado',
    group: mandatory,
  );
  const restaurants = Category(
    id: 'c-restaurantes',
    code: 'restaurantes',
    name: 'Restaurantes',
    group: mandatory,
  );
  const ifoodRule = CategorizationRule(
    id: 'r-ifood',
    field: MatchField.description,
    matchType: MatchType.contains,
    pattern: 'ifood',
    categoryId: 'c-restaurantes',
  );
  const padariaRule = CategorizationRule(
    id: 'r-padaria',
    field: MatchField.merchant,
    matchType: MatchType.exact,
    pattern: 'padaria pao quente',
    categoryId: 'c-mercado',
  );

  Future<void> pumpPage(
    WidgetTester tester,
    FakeCategorizationRuleRepository rules,
  ) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = FakeCategoryCatalog(
      groups: [mandatory],
      categories: [groceries, restaurants],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoryRepositoryProvider.overrideWithValue(catalog),
          categorizationRuleRepositoryProvider.overrideWithValue(rules),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: RegrasPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(
    WidgetTester tester, {
    required String text,
    String? categoryName,
  }) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Texto'), text);
    if (categoryName != null) {
      await tester.tap(find.text('Escolher categoria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(categoryName).last);
      await tester.pumpAndSettle();
    }
  }

  group('com dados', () {
    testWidgets('lista cada regra com o tipo, o texto e a categoria', (
      tester,
    ) async {
      await pumpPage(
        tester,
        FakeCategorizationRuleRepository([ifoodRule, padariaRule]),
      );

      expect(find.text('contém'), findsOneWidget);
      expect(find.text('ifood'), findsOneWidget);
      expect(find.text('Restaurantes'), findsOneWidget);
      expect(find.text('é igual a'), findsOneWidget);
      expect(find.text('padaria pao quente'), findsOneWidget);
      expect(find.text('Mercado'), findsOneWidget);
    });

    testWidgets('o filtro acha pelo texto ou pela categoria', (tester) async {
      await pumpPage(
        tester,
        FakeCategorizationRuleRepository([ifoodRule, padariaRule]),
      );

      await tester.enterText(find.byType(TextField), 'MERCADO');
      await tester.pumpAndSettle();

      expect(find.text('padaria pao quente'), findsOneWidget);
      expect(find.text('ifood'), findsNothing);
    });

    testWidgets('filtro sem resultado diz o que foi buscado e limpa', (
      tester,
    ) async {
      await pumpPage(tester, FakeCategorizationRuleRepository([ifoodRule]));

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma regra com "zzz".'), findsOneWidget);

      await tester.tap(find.text('Limpar filtro'));
      await tester.pumpAndSettle();
      expect(find.text('ifood'), findsOneWidget);
    });
  });

  group('sem dados e com erro', () {
    testWidgets('sem regras, explica e oferece criar a primeira', (
      tester,
    ) async {
      await pumpPage(tester, FakeCategorizationRuleRepository());

      expect(find.textContaining('Nenhuma regra ainda'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Nova regra'), findsOneWidget);
    });

    testWidgets('quando a leitura falha, avisa e oferece tentar de novo', (
      tester,
    ) async {
      final rules = FakeCategorizationRuleRepository([ifoodRule])
        ..shouldFail = true;
      await pumpPage(tester, rules);

      expect(find.textContaining('Não foi possível carregar'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  });

  group('criar e editar', () {
    testWidgets('cria uma regra "contém" e ela aparece na lista', (
      tester,
    ) async {
      final rules = FakeCategorizationRuleRepository();
      await pumpPage(tester, rules);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Nova regra'));
      await tester.pumpAndSettle();
      await fillForm(tester, text: 'Uber', categoryName: 'Restaurantes');
      await tester.tap(find.text('Salvar regra'));
      await tester.pumpAndSettle();

      final [created] = rules.rules;
      expect(created.matchType, MatchType.contains);
      expect(created.pattern, 'uber');
      expect(created.categoryId, 'c-restaurantes');
      expect(find.text('uber'), findsOneWidget);
    });

    testWidgets(
      'texto curto e categoria faltando mostram o problema no campo',
      (tester) async {
        final rules = FakeCategorizationRuleRepository();
        await pumpPage(tester, rules);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Nova regra'));
        await tester.pumpAndSettle();
        await fillForm(tester, text: 'ab');
        await tester.tap(find.text('Salvar regra'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Use pelo menos 3 letras'), findsOneWidget);
        expect(find.text('Escolha a categoria.'), findsOneWidget);
        expect(rules.rules, isEmpty);
      },
    );

    testWidgets('regra repetida mostra a mensagem no campo de texto', (
      tester,
    ) async {
      final rules = FakeCategorizationRuleRepository([ifoodRule]);
      await pumpPage(tester, rules);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Nova regra'));
      await tester.pumpAndSettle();
      await fillForm(tester, text: 'iFood', categoryName: 'Mercado');
      await tester.tap(find.text('Salvar regra'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Já existe a regra "contém ifood"'),
        findsOneWidget,
      );
      expect(rules.rules, hasLength(1));
    });

    testWidgets('falha ao salvar mostra aviso e deixa tentar de novo', (
      tester,
    ) async {
      final rules = FakeCategorizationRuleRepository()..shouldFailToSave = true;
      await pumpPage(tester, rules);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Nova regra'));
      await tester.pumpAndSettle();
      await fillForm(tester, text: 'uber', categoryName: 'Mercado');
      await tester.tap(find.text('Salvar regra'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Não foi possível salvar a regra'),
        findsOneWidget,
      );
    });

    testWidgets('editar uma regra troca a categoria', (tester) async {
      final rules = FakeCategorizationRuleRepository([ifoodRule]);
      await pumpPage(tester, rules);

      await tester.tap(find.text('ifood'));
      await tester.pumpAndSettle();
      expect(find.text('Editar regra'), findsOneWidget);
      await tester.tap(find.byType(CategoryField));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mercado').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar regra'));
      await tester.pumpAndSettle();

      expect(rules.rules.single.categoryId, 'c-mercado');
      expect(rules.rules.single.id, 'r-ifood');
    });
  });

  group('excluir', () {
    testWidgets('exclui com "Desfazer" para trazer a regra de volta', (
      tester,
    ) async {
      final rules = FakeCategorizationRuleRepository([ifoodRule]);
      await pumpPage(tester, rules);

      await tester.tap(find.byTooltip('Excluir a regra "ifood"'));
      await tester.pumpAndSettle();
      expect(rules.rules, isEmpty);
      expect(find.textContaining('Nenhuma regra ainda'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(rules.rules, hasLength(1));
      expect(find.text('ifood'), findsOneWidget);
    });
  });
}
