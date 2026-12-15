import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/plano/plano_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../lancamentos/fake_lancamentos_repositories.dart';
import 'fake_budget_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const renda = CategoryGroup(
    id: 'g-renda',
    code: 'renda',
    name: 'Renda',
    kind: CategoryGroupKind.income,
    colorHex: '#8cc63f',
  );
  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    code: 'obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const neutra = CategoryGroup(
    id: 'g-neutra',
    code: 'neutra',
    name: 'Neutra',
    kind: CategoryGroupKind.neutral,
    colorHex: '#8b918e',
  );
  const salario = Category(id: 'c-salario', name: 'Salário', group: renda);
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    group: obrigatorias,
  );
  const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
  const fatura = Category(
    id: 'c-fatura',
    name: 'Pagamento de fatura',
    group: neutra,
  );
  final december = Month(2026, 12);

  BudgetEntry entry(
    Category category,
    int averageCents,
    int goalCents, {
    Month? from,
  }) => BudgetEntry(
    categoryId: category.id,
    effectiveMonth: from ?? Month(2026, 1),
    values: BudgetValues(
      average: Money.fromCents(averageCents),
      goal: Money.fromCents(goalCents),
    ),
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    required FakeBudgetRepository budgets,
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          budgetRepositoryProvider.overrideWithValue(budgets),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([salario, mercado, casa, fatura]),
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

  testWidgets('sem plano, explica e oferece adicionar a primeira meta', (
    tester,
  ) async {
    await pumpPage(tester, budgets: FakeBudgetRepository());

    expect(find.textContaining('Nenhuma meta neste período'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Adicionar meta'), findsOneWidget);
    expect(find.text('Despesas obrigatórias'), findsOneWidget);
    expect(find.text('Neutra'), findsNothing);
  });

  testWidgets('mostra renda, gastos e o saldo do plano de hoje', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [
          entry(salario, 800000, 800000),
          entry(mercado, 150000, 120000),
        ],
      ),
    );

    expect(find.text('Sobra por mês, pelas médias'), findsOneWidget);
    expect(find.text('Média R\$ 1.500,00 · Meta R\$ 1.200,00'), findsOneWidget);
  });

  testWidgets('cada meta diz quanto resta, quanto passou ou que falta meta', (
    tester,
  ) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(
        entries: [entry(mercado, 150000, 120000), entry(casa, 50000, 40000)],
        spending: {
          mercado.id: const Money.fromCents(45990),
          casa.id: const Money.fromCents(51000),
          fatura.id: const Money.fromCents(320000),
        },
      ),
    );

    expect(find.text('Mês: R\$ 459,90 (restam R\$ 740,10)'), findsOneWidget);
    expect(find.text('Mês: R\$ 510,00 (passou R\$ 110,00)'), findsOneWidget);
    expect(find.text('Pagamento de fatura'), findsNothing);
  });

  testWidgets('mês passado fica só para consulta', (tester) async {
    await pumpPage(
      tester,
      budgets: FakeBudgetRepository(entries: [entry(mercado, 150000, 120000)]),
    );

    await tester.tap(find.byTooltip('Mês anterior'));
    await tester.pumpAndSettle();

    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(
      find.textContaining('Mês passado: só para consulta'),
      findsOneWidget,
    );
    final addButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Meses passados são só para consulta'),
        matching: find.byType(IconButton),
      ),
    );
    expect(addButton.onPressed, isNull);
  });

  testWidgets('no ano, as setas andam um ano e o gasto é do ano todo', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Anual').last);
    await tester.pumpAndSettle();

    expect(find.text('Ano de 2026'), findsOneWidget);
    expect(budgets.requestedSpending.last, (
      from: Month(2026, 1),
      to: Month(2026, 12),
    ));
    expect(find.textContaining('Meta: R\$ 14.400,00'), findsOneWidget);
  });

  testWidgets('editar a meta pelo nome aceita conta e grava no mês atual', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Meta mensal'),
      '20*21',
    );
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    final save = budgets.saved.single;
    expect(save.month, december);
    expect(save.drafts.single.values.goal, const Money.fromCents(42000));
    expect(save.drafts.single.values.average, const Money.fromCents(150000));
  });

  testWidgets('editar por classificação em valores anuais grava por mês', (
    tester,
  ) async {
    final budgets = FakeBudgetRepository(
      entries: [entry(mercado, 150000, 120000)],
    );
    await pumpPage(tester, budgets: budgets);

    await tester.tap(find.text('Editar').at(1));
    await tester.pumpAndSettle();
    // O último "Anual" é o do painel, que fica por cima da tela.
    await tester.tap(find.text('Anual').last);
    await tester.pumpAndSettle();

    expect(find.text('18.000,00'), findsOneWidget);
    await tester.enterText(find.text('18.000,00'), '12.000,00');
    await tester.tap(find.text('Salvar médias'));
    await tester.pumpAndSettle();

    final drafts = {
      for (final draft in budgets.saved.single.drafts)
        draft.categoryId: draft.values,
    };
    expect(drafts[mercado.id]!.average, const Money.fromCents(100000));
    expect(drafts[mercado.id]!.goal, const Money.fromCents(120000));
    expect(drafts[casa.id], BudgetValues.zero);
  });

  testWidgets('se o plano não carrega, diz o que houve e oferece tentar', (
    tester,
  ) async {
    await pumpPage(tester, budgets: FakeBudgetRepository(failsToLoad: true));

    expect(
      find.textContaining('Não foi possível carregar o plano.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Não foi possível carregar as metas.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsNWidgets(2));
  });
}
