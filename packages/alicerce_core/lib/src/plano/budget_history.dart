import '../shared/month.dart';
import 'budget_entry.dart';
import 'budget_values.dart';
import 'subcategory_budget.dart';

/// Todas as versões do plano da família, para saber a média e a meta de
/// cada categoria em qualquer mês (ADR 0012).
///
/// A versão que vale num mês é a mais recente com `effectiveMonth` até
/// aquele mês. Antes da primeira versão, a categoria está fora do plano.
///
/// ```dart
/// final history = BudgetHistory(entries);
/// history.valuesIn('mercado', Month(2026, 3)); // versão de março ou anterior
/// ```
final class BudgetHistory {
  BudgetHistory(Iterable<BudgetEntry> entries)
    : _versionsByCategory = _groupNewestFirst(entries);

  /// As versões das subcategorias: o id da subcategoria faz o papel do id da
  /// categoria em [valuesIn], [allValuesIn] e [sumOver].
  factory BudgetHistory.ofSubcategories(
    Iterable<SubcategoryBudgetEntry> entries,
  ) => BudgetHistory([
    for (final entry in entries)
      BudgetEntry(
        categoryId: entry.subcategoryId,
        effectiveMonth: entry.effectiveMonth,
        values: entry.values,
      ),
  ]);

  static final empty = BudgetHistory(const []);

  /// Versões de cada categoria, da mais nova para a mais antiga.
  final Map<String, List<BudgetEntry>> _versionsByCategory;

  /// Categorias com alguma versão gravada.
  Iterable<String> get categoryIds => _versionsByCategory.keys;

  /// Média e meta da categoria que valem em [month].
  BudgetValues valuesIn(String categoryId, Month month) {
    final versions = _versionsByCategory[categoryId] ?? const [];
    for (final version in versions) {
      if (!version.effectiveMonth.isAfter(month)) return version.values;
    }
    return BudgetValues.zero;
  }

  /// Média e meta de todas as categorias do plano que valem em [month]; as
  /// zeradas ficam de fora.
  Map<String, BudgetValues> allValuesIn(Month month) => {
    for (final categoryId in categoryIds)
      if (valuesIn(categoryId, month) case final values when !values.isZero)
        categoryId: values,
  };

  /// Soma da média e da meta da categoria em cada mês de [months]: no ano,
  /// cada mês conta com a versão que valia nele.
  BudgetValues sumOver(String categoryId, Iterable<Month> months) => months
      .map((month) => valuesIn(categoryId, month))
      .fold(BudgetValues.zero, (total, values) => total + values);

  static Map<String, List<BudgetEntry>> _groupNewestFirst(
    Iterable<BudgetEntry> entries,
  ) {
    final grouped = <String, List<BudgetEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.categoryId, () => []).add(entry);
    }
    for (final versions in grouped.values) {
      versions.sort((a, b) => b.effectiveMonth.compareTo(a.effectiveMonth));
    }
    return grouped;
  }
}
