import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/plano/plano_page.dart';
import 'package:alicerce_app/features/plano/widgets/goals_card.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../categorias/fake_category_catalog.dart';
import '../investimentos/fake_investment_repository.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';
import 'fake_budget_repository.dart';
import 'fake_household_repository.dart';
import 'fake_subcategory_budget_repository.dart';

/// Metas por subcategoria na tela Plano (PLA-14, ADR 0013). Hoje: 14/12/2026.
void main() {
  /// Os nomes das categorias também aparecem na tabela meta × gasto × restante.
  Finder inGoalsCard(Finder finder) =>
      find.descendant(of: find.byType(GoalsCard), matching: finder);

  setUpAll(() => initializeDateFormatting('pt_BR'));

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#257de0',
  );
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: obrigatorias,
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
  const agua = Subcategory(id: 's-agua', categoryId: 'c-casa', name: 'Água');
  const energia = Subcategory(
    id: 's-energia',
    categoryId: 'c-casa',
    name: 'Energia',
  );
  const antiga = Subcategory(
    id: 's-gas',
    categoryId: 'c-casa',
    name: 'Gás',
    isArchived: true,
  );
  final december = Month(2026, 12);

  BudgetValues values(int averageCents, int goalCents) => BudgetValues(
    average: Money.fromCents(averageCents),
    goal: Money.fromCents(goalCents),
  );

  BudgetEntry categoryEntry(Category category, BudgetValues values) =>
      BudgetEntry(
        categoryId: category.id,
        effectiveMonth: Month(2026, 1),
        values: values,
      );

  SubcategoryBudgetEntry subcategoryEntry(
    Subcategory subcategory,
    BudgetValues values,
  ) => SubcategoryBudgetEntry(
    subcategoryId: subcategory.id,
    effectiveMonth: Month(2026, 1),
    values: values,
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeBudgetRepository budgets,
    required FakeSubcategoryBudgetRepository subcategoryBudgets,
    List<Subcategory> subcategories = const [agua, energia],
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          budgetRepositoryProvider.overrideWithValue(budgets),
          subcategoryBudgetRepositoryProvider.overrideWithValue(
            subcategoryBudgets,
          ),
          investmentRepositoryProvider.overrideWithValue(
            FakeInvestmentRepository(),
          ),
          householdRepositoryProvider.overrideWithValue(
            FakeHouseholdRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([mercado, casa]),
          ),
          categoryCatalogRepositoryProvider.overrideWithValue(
            FakeCategoryCatalog(
              groups: const [],
              categories: const [],
              subcategories: subcategories,
            ),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 14)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: PlanoPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  FakeSubcategoryBudgetRepository subcategoryRepository(
    FakeBudgetRepository budgets, {
    List<SubcategoryBudgetEntry> entries = const [],
    Map<String, Money> spending = const {},
  }) => FakeSubcategoryBudgetRepository(
    entries: entries,
    spending: spending,
    subcategories: const [agua, energia, antiga],
    categoryBudgets: budgets,
  );

  Future<void> openCategoryForm(WidgetTester tester) async {
    await tester.tap(inGoalsCard(find.text('Casa')));
    await tester.pumpAndSettle();
  }

  testWidgets('categoria com subcategorias oferece detalhar, sem começar '
      'detalhada', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(50000, 40000))],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(budgets),
    );

    await openCategoryForm(tester);

    expect(
      find.widgetWithText(TextFormField, 'Valor médio mensal'),
      findsOneWidget,
    );
    expect(find.text('Detalhar por subcategoria'), findsOneWidget);
  });

  testWidgets('categoria sem subcategorias não oferece detalhar', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(mercado, values(150000, 120000))],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(budgets),
    );

    await tester.tap(inGoalsCard(find.text('Mercado')));
    await tester.pumpAndSettle();

    expect(find.text('Detalhar por subcategoria'), findsNothing);
  });

  testWidgets('detalhar mostra um par de campos por subcategoria e a soma '
      'acompanha a digitação', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(50000, 40000))],
    );
    final subcategoryBudgets = subcategoryRepository(budgets);
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryBudgets,
    );

    await openCategoryForm(tester);
    await tester.tap(find.text('Detalhar por subcategoria'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Média de Água'),
      '90',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meta de Água'),
      '80',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Média de Energia'),
      '210',
    );
    await tester.pump();

    expect(find.text('Gás (arquivada)'), findsNothing);
    expect(
      find.text('Total da categoria: média R\$ 300,00 · meta R\$ 80,00'),
      findsOneWidget,
    );
  });

  testWidgets('salvar detalhado grava cada subcategoria e a soma na '
      'categoria', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(50000, 40000))],
    );
    final subcategoryBudgets = subcategoryRepository(budgets);
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryBudgets,
    );

    await openCategoryForm(tester);
    await tester.tap(find.text('Detalhar por subcategoria'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Média de Água'),
      '90',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meta de Água'),
      '80',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Média de Energia'),
      '210',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meta de Energia'),
      '180',
    );
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    final save = subcategoryBudgets.saved.single;
    expect(save.month, december);
    expect(save.categoryId, casa.id);
    expect(
      {for (final draft in save.drafts) draft.subcategoryId: draft.values},
      {agua.id: values(9000, 8000), energia.id: values(21000, 18000)},
    );
    expect(budgets.saved.single.drafts.single.categoryId, casa.id);
    expect(budgets.saved.single.drafts.single.values, values(30000, 26000));
    expect(find.text('Salvar meta'), findsNothing);
  });

  testWidgets('categoria que já vem das subcategorias abre detalhada, com o '
      'gasto do mês de cada uma', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(30000, 26000))],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(
        budgets,
        entries: [
          subcategoryEntry(agua, values(9000, 8000)),
          subcategoryEntry(energia, values(21000, 18000)),
        ],
        spending: {agua.id: const Money.fromCents(10000)},
      ),
    );

    await openCategoryForm(tester);

    expect(find.text('Detalhar por subcategoria'), findsNothing);
    expect(find.text('Gasto em dezembro: R\$ 100,00'), findsOneWidget);
    expect(find.text('Gasto em dezembro: R\$ 0,00'), findsOneWidget);
    expect(
      find.text('Total da categoria: média R\$ 300,00 · meta R\$ 260,00'),
      findsOneWidget,
    );
  });

  testWidgets('subcategoria arquivada só aparece se ainda tem valor', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(40000, 40000))],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(
        budgets,
        entries: [
          subcategoryEntry(agua, values(9000, 8000)),
          subcategoryEntry(antiga, values(10000, 10000)),
        ],
      ),
      subcategories: const [agua, energia, antiga],
    );

    await openCategoryForm(tester);

    expect(find.text('Gás (arquivada)'), findsOneWidget);
  });

  testWidgets('zerar todas as subcategorias tira a categoria do plano', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [categoryEntry(casa, values(30000, 26000))],
    );
    final subcategoryBudgets = subcategoryRepository(
      budgets,
      entries: [
        subcategoryEntry(agua, values(9000, 8000)),
        subcategoryEntry(energia, values(21000, 18000)),
      ],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryBudgets,
    );

    await openCategoryForm(tester);
    for (final label in [
      'Média de Água',
      'Meta de Água',
      'Média de Energia',
      'Meta de Energia',
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), '0');
    }
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    expect(budgets.saved.single.drafts.single.values, BudgetValues.zero);
  });

  testWidgets('na edição por classificação, a categoria das subcategorias '
      'fica só para leitura e não é regravada', (tester) async {
    final budgets = FakeBudgetRepository(
      entries: [
        categoryEntry(mercado, values(150000, 120000)),
        categoryEntry(casa, values(30000, 26000)),
      ],
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(
        budgets,
        entries: [
          subcategoryEntry(agua, values(9000, 8000)),
          subcategoryEntry(energia, values(21000, 18000)),
        ],
      ),
    );

    await tester.tap(find.text('Editar').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Soma das subcategorias'), findsOneWidget);
    expect(find.text('Média R\$ 300,00 · Meta R\$ 260,00'), findsWidgets);

    await tester.tap(find.text('Salvar médias'));
    await tester.pumpAndSettle();

    expect(budgets.saved.single.drafts.map((d) => d.categoryId), [mercado.id]);
  });

  testWidgets('recalcular médias não mexe na categoria das subcategorias', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [
        categoryEntry(mercado, values(150000, 120000)),
        categoryEntry(casa, values(30000, 26000)),
      ],
      spending: {
        mercado.id: const Money.fromCents(459000),
        casa.id: const Money.fromCents(900000),
      },
    );
    await pumpPage(
      tester,
      budgets: budgets,
      subcategoryBudgets: subcategoryRepository(
        budgets,
        entries: [
          subcategoryEntry(agua, values(9000, 8000)),
          subcategoryEntry(energia, values(21000, 18000)),
        ],
      ),
    );

    await tester.tap(find.text('Recalcular médias'));
    await tester.pumpAndSettle();

    expect(budgets.saved.single.drafts.map((d) => d.categoryId), [mercado.id]);
  });
}
