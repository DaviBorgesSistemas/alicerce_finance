import '../categorias/category_catalog_repository.dart';
import '../categorias/subcategory_draft.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'budget_entry.dart';
import 'budget_history.dart';
import 'budget_repository.dart';
import 'budget_values.dart';
import 'spreadsheet_goals.dart';
import 'subcategory_budget.dart';
import 'subcategory_budget_repository.dart';

/// O que a importação das metas fez, para mostrar ao usuário.
final class GoalsImportResult {
  const GoalsImportResult({
    required this.goalCount,
    required this.createdSubcategoryCount,
  });

  /// Quantas metas (de categoria ou de subcategoria) foram gravadas.
  final int goalCount;

  /// Subcategorias que não existiam e foram criadas para receber a meta.
  final int createdSubcategoryCount;
}

/// Grava as metas de [plan] como a versão de [month] do plano: cria as
/// subcategorias que faltam e muda só a **meta**; a média de cada categoria
/// e subcategoria continua a que já valia no mês.
///
/// As subcategorias são casadas pelo nome, sem diferenciar acento nem
/// maiúsculas. Meta igual à atual não gera versão nova.
Future<GoalsImportResult> applyGoalsImport({
  required GoalsImportPlan plan,
  required Month month,
  required CategoryCatalogRepository catalog,
  required BudgetRepository budgets,
  required SubcategoryBudgetRepository subcategoryBudgets,
}) async {
  final existing = await catalog.watchSubcategories().first;
  final subcategoryHistory = BudgetHistory.ofSubcategories(
    await subcategoryBudgets.watchEntries().first,
  );

  var createdCount = 0;
  for (final MapEntry(key: categoryId, value: goalsByName)
      in plan.subcategoryGoals.entries) {
    final drafts = <SubcategoryBudgetDraft>[];
    for (final MapEntry(key: name, value: goal) in goalsByName.entries) {
      final key = normalizeForSearch(name);
      final matches = existing.where(
        (subcategory) =>
            subcategory.categoryId == categoryId &&
            !subcategory.isArchived &&
            normalizeForSearch(subcategory.name) == key,
      );
      final String subcategoryId;
      if (matches.isEmpty) {
        subcategoryId = await catalog.createSubcategory(
          categoryId,
          SubcategoryDraft(name: name),
        );
        createdCount++;
      } else {
        subcategoryId = matches.first.id;
      }
      final current = subcategoryHistory.valuesIn(subcategoryId, month);
      drafts.add(
        SubcategoryBudgetDraft(
          subcategoryId: subcategoryId,
          values: BudgetValues(average: current.average, goal: goal),
        ),
      );
    }
    await subcategoryBudgets.save(
      month,
      categoryId: categoryId,
      drafts: drafts,
    );
  }

  final categoryHistory = BudgetHistory(await budgets.watchEntries().first);
  await budgets.save(month, [
    for (final MapEntry(key: categoryId, value: goal)
        in plan.categoryGoals.entries)
      CategoryBudgetDraft(
        categoryId: categoryId,
        values: BudgetValues(
          average: categoryHistory.valuesIn(categoryId, month).average,
          goal: goal,
        ),
      ),
  ]);

  return GoalsImportResult(
    goalCount: plan.goalCount,
    createdSubcategoryCount: createdCount,
  );
}
