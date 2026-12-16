import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';

import 'fake_budget_repository.dart';

/// Metas por subcategoria em memória para os testes de tela. Como o
/// repositório de verdade, a gravação põe na categoria a soma das
/// subcategorias dela, pelo [categoryBudgets].
final class FakeSubcategoryBudgetRepository
    implements SubcategoryBudgetRepository {
  FakeSubcategoryBudgetRepository({
    List<SubcategoryBudgetEntry> entries = const [],
    this.spending = const {},
    this.subcategories = const [],
    this.categoryBudgets,
  }) : _entries = [...entries];

  final List<SubcategoryBudgetEntry> _entries;
  final Map<String, Money> spending;

  /// As subcategorias da família, para achar as da categoria na soma.
  final List<Subcategory> subcategories;
  final FakeBudgetRepository? categoryBudgets;
  final _changes = StreamController<void>.broadcast();

  /// O que cada gravação recebeu, na ordem.
  final saved =
      <
        ({Month month, String categoryId, List<SubcategoryBudgetDraft> drafts})
      >[];

  @override
  Stream<List<SubcategoryBudgetEntry>> watchEntries() async* {
    yield [..._entries];
    await for (final _ in _changes.stream) {
      yield [..._entries];
    }
  }

  @override
  Stream<Map<String, Money>> watchSpending({
    required Month from,
    required Month to,
  }) => Stream.value(spending);

  @override
  Future<void> save(
    Month month, {
    required String categoryId,
    required Iterable<SubcategoryBudgetDraft> drafts,
  }) async {
    final list = drafts.toList();
    saved.add((month: month, categoryId: categoryId, drafts: list));
    for (final draft in list) {
      _entries
        ..removeWhere(
          (entry) =>
              entry.subcategoryId == draft.subcategoryId &&
              entry.effectiveMonth == month,
        )
        ..add(
          SubcategoryBudgetEntry(
            subcategoryId: draft.subcategoryId,
            effectiveMonth: month,
            values: draft.values,
          ),
        );
    }
    _changes.add(null);

    final history = BudgetHistory.ofSubcategories(_entries);
    final total = subcategories
        .where((subcategory) => subcategory.categoryId == categoryId)
        .map((subcategory) => history.valuesIn(subcategory.id, month))
        .fold(BudgetValues.zero, (sum, values) => sum + values);
    await categoryBudgets?.save(month, [
      CategoryBudgetDraft(categoryId: categoryId, values: total),
    ]);
  }
}
