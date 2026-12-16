import '../categorias/category.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import 'budget_entry.dart';
import 'budget_values.dart';

/// Recalcula as médias do plano pelo que a família gastou (ou recebeu) nos
/// últimos meses fechados (PLA-03).
///
/// - A média nova é a soma do período dividida por
///   [AverageRecalculation.monthCount], arredondada ao centavo.
/// - As metas não mudam; só a categoria que ainda não estava no plano
///   começa com a meta igual à média (como no protótipo).
/// - Categoria sem lançamentos no período fica como está; a neutra fica
///   de fora; a arquivada só é recalculada se já estiver no plano.
/// - Categoria com valores por subcategoria também fica como está: a média
///   dela é a soma das subcategorias, que a família ajusta uma a uma
///   (ADR 0013).
///
/// ```dart
/// final months = AverageRecalculation.monthsBefore(Month(2026, 12));
/// // months.from = setembro, months.to = novembro
/// final recalculation = AverageRecalculation.of(
///   firstMonth: months.from,
///   lastMonth: months.to,
///   categories: categories,
///   currentValues: plan,
///   spending: spentFromSeptemberToNovember,
/// );
/// await repository.save(Month(2026, 12), recalculation.drafts);
/// ```
final class AverageRecalculation {
  const AverageRecalculation({
    required this.firstMonth,
    required this.lastMonth,
    required this.hasSpending,
    required this.drafts,
  });

  /// [spending] é o saído por categoria de [firstMonth] a [lastMonth], como
  /// o `BudgetRepository.watchSpending` devolve (renda vem negativa);
  /// [currentValues] é o plano que vale hoje.
  factory AverageRecalculation.of({
    required Month firstMonth,
    required Month lastMonth,
    required List<Category> categories,
    required Map<String, BudgetValues> currentValues,
    required Map<String, Money> spending,
    Set<String> categoryIdsBudgetedBySubcategory = const {},
  }) {
    final drafts = <CategoryBudgetDraft>[];
    var hasSpending = false;

    for (final category in categories) {
      if (category.group.kind == CategoryGroupKind.neutral) continue;
      if (categoryIdsBudgetedBySubcategory.contains(category.id)) continue;
      final spent = spending[category.id];
      if (spent == null) continue;
      hasSpending = true;

      final current = currentValues[category.id] ?? BudgetValues.zero;
      if (category.isArchived && current.isZero) continue;

      final average = _monthlyAverage(spent, category.group.kind);
      final values = BudgetValues(
        average: average,
        goal: current.isZero ? average : current.goal,
      );
      if (values == current) continue;
      drafts.add(CategoryBudgetDraft(categoryId: category.id, values: values));
    }

    return AverageRecalculation(
      firstMonth: firstMonth,
      lastMonth: lastMonth,
      hasSpending: hasSpending,
      drafts: drafts,
    );
  }

  /// Quantos meses fechados entram na média.
  static const monthCount = 3;

  /// Os [monthCount] meses fechados antes de [currentMonth]: em dezembro,
  /// de setembro a novembro.
  static ({Month from, Month to}) monthsBefore(Month currentMonth) =>
      (from: currentMonth.plus(-monthCount), to: currentMonth.previous);

  final Month firstMonth;
  final Month lastMonth;

  /// Houve lançamentos em alguma categoria do plano no período. Sem eles,
  /// não há o que recalcular.
  final bool hasSpending;

  /// Médias que mudam, prontas para gravar; vazia se já estão em dia.
  final List<CategoryBudgetDraft> drafts;

  /// Na renda, o que entrou; nos gastos e investimentos, o que saiu. Se os
  /// estornos superaram o gasto, a média fica zero (nunca negativa).
  static Money _monthlyAverage(Money spent, CategoryGroupKind kind) {
    final total = kind == CategoryGroupKind.income ? -spent : spent;
    if (total.isNegative) return Money.zero;
    return total.dividedBy(monthCount);
  }
}
