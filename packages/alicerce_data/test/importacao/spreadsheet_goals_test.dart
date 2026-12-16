import 'dart:io';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

/// A aba "Metas" da planilha real da família contra o catálogo padrão.
void main() {
  late AppDatabase database;
  late List<Category> categories;
  late GoalsImportPlan plan;
  late SyncedWriter writer;
  late String householdId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    writer = await SyncedWriter.open(database);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Família', holders: ['Ana']),
    );
    categories = await DriftCategoryRepository(
      database: database,
      householdId: householdId,
    ).watchAll().first;

    final bytes = File(
      '../../docs/referencia/Financeiro 2026.xlsx',
    ).readAsBytesSync();
    plan = planGoalsImport(
      goals: readSpreadsheetGoals(bytes),
      categories: categories,
    );
  });

  tearDown(() => database.close());

  Category categoryNamed(String name, {String groupCode = 'obrig'}) =>
      categories.singleWhere(
        (category) => category.name == name && category.group.code == groupCode,
      );

  test('meta de categoria sem subcategorias vem direto da planilha', () {
    expect(
      plan.categoryGoals[categoryNamed('Esportes', groupCode: 'naoobrig').id],
      const Money.fromCents(19990),
    );
    expect(
      plan.categoryGoals[categoryNamed(
        'Restaurantes',
        groupCode: 'naoobrig',
      ).id],
      const Money.fromCents(25000),
    );
  });

  test('meta de subcategoria vence a da categoria', () {
    final home = categoryNamed('Casa');

    final goals = plan.subcategoryGoals[home.id]!;

    expect(goals['Condomínio'], const Money.fromCents(64418));
    expect(goals['Água'], const Money.fromCents(10404));
    expect(plan.categoryGoals.containsKey(home.id), isFalse);
  });

  test('subcategoria com o nome de uma categoria fica na categoria certa', () {
    final family = categories.singleWhere(
      (category) => category.code == 'filhos',
    );

    final goals = plan.subcategoryGoals[family.id]!;

    expect(goals['Creche'], const Money.fromCents(352196));
  });

  test('a classificação Dízimo vira meta da categoria Dízimo', () {
    final tithe = categories.singleWhere(
      (category) => category.code == 'dizimo',
    );

    expect(plan.categoryGoals[tithe.id], const Money.fromCents(126400));
  });

  test('nomes sem correspondente no Alicerce são avisados, com valor', () {
    expect(plan.unmatchedNames, containsAll(['DAS', 'Claude']));
    expect(plan.unmatchedNames, isNot(contains('Condomínio')));
    expect(plan.unmatchedNames, isNot(contains('Marmita Ana')));
  });

  test('planilha sem a aba Metas é recusada com explicação', () {
    expect(
      () => readSpreadsheetGoals(
        File(
          '../../docs/referencia/Financeiro 2026.xlsx',
        ).readAsBytesSync().sublist(0, 10),
      ),
      throwsA(isA<StatementFileUnrecognized>()),
    );
  });

  group('ao gravar', () {
    final month = Month(2026, 12);
    late DriftCategoryCatalogRepository catalog;
    late DriftBudgetRepository budgets;
    late DriftSubcategoryBudgetRepository subcategoryBudgets;

    setUp(() {
      catalog = DriftCategoryCatalogRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      );
      budgets = DriftBudgetRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      );
      subcategoryBudgets = DriftSubcategoryBudgetRepository(
        database: database,
        writer: writer,
        householdId: householdId,
        categoryBudgets: budgets,
      );
    });

    Future<GoalsImportResult> apply() => applyGoalsImport(
      plan: plan,
      month: month,
      catalog: catalog,
      budgets: budgets,
      subcategoryBudgets: subcategoryBudgets,
    );

    test('cria as subcategorias e a meta da categoria vira a soma', () async {
      final result = await apply();

      expect(result.createdSubcategoryCount, greaterThan(0));
      final home = categoryNamed('Casa');
      final history = BudgetHistory(await budgets.watchEntries().first);
      expect(
        history.valuesIn(home.id, month).goal,
        const Money.fromCents(124562),
      );
    });

    test('a média que já valia no mês continua', () async {
      final sports = categoryNamed('Esportes', groupCode: 'naoobrig');
      await budgets.save(month, [
        CategoryBudgetDraft(
          categoryId: sports.id,
          values: const BudgetValues(
            average: Money.fromCents(30000),
            goal: Money.fromCents(30000),
          ),
        ),
      ]);

      await apply();

      final values = BudgetHistory(
        await budgets.watchEntries().first,
      ).valuesIn(sports.id, month);
      expect(values.average, const Money.fromCents(30000));
      expect(values.goal, const Money.fromCents(19990));
    });

    test('importar de novo não cria subcategorias repetidas', () async {
      await apply();

      final second = await apply();

      expect(second.createdSubcategoryCount, 0);
    });
  });
}
