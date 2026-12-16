import '../categorias/category.dart';
import '../familia/person.dart';
import '../lancamentos/month_summary.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'cash_flow_report.dart';
import 'category_month_total.dart';
import 'person_month_income.dart';

/// O resumo de um ano civil, base para a declaração do imposto de renda:
/// entradas, saídas e resultado mês a mês, o total de cada categoria
/// agrupado por classificação e a renda de cada titular.
///
/// - Conta como as telas do mês: a classificação neutra (transferências,
///   faturas, resgates) fica fora e o lançamento sem categoria conta pelo
///   sinal ([MonthSummary]).
/// - Num ano fechado aparecem os 12 meses; no ano atual, de janeiro até o
///   mês de hoje (o último ainda em andamento).
/// - Os totais por categoria descontam os estornos; categoria cujo total no
///   ano não é positivo não aparece.
///
/// ```dart
/// final report = AnnualReport.build(
///   year: 2026,
///   currentMonth: Month(2026, 12),
///   totals: totals,
///   categoriesById: categoriesById,
///   incomeByPerson: incomeByPerson,
///   holders: holders,
/// );
/// report.net; // o que sobrou no ano
/// ```
final class AnnualReport {
  const AnnualReport._({
    required this.year,
    required this.isInProgress,
    required this.months,
    required this.incomeGroups,
    required this.expenseGroups,
    required this.uncategorizedIncome,
    required this.uncategorizedExpense,
    required this.holderIncomes,
    required this.unassignedIncome,
  });

  factory AnnualReport.build({
    required int year,
    required Month currentMonth,
    required Iterable<CategoryMonthTotal> totals,
    required Map<String, Category> categoriesById,
    required Iterable<PersonMonthIncome> incomeByPerson,
    required Iterable<Person> holders,
  }) {
    final yearTotals = [
      for (final total in totals)
        if (total.month.year == year) total,
    ];
    final yearIncomes = [
      for (final income in incomeByPerson)
        if (income.month.year == year) income,
    ];
    final isInProgress = year == currentMonth.year;
    final lastMonthNumber = isInProgress ? currentMonth.month : 12;
    final summaries = _summariesByMonth(yearTotals, categoriesById);

    final unassignedIncome = Money.sum([
      for (final income in yearIncomes)
        if (income.personId == null) income.income,
    ]);
    return AnnualReport._(
      year: year,
      isInProgress: isInProgress,
      months: [
        if (year <= currentMonth.year)
          for (var number = 1; number <= lastMonthNumber; number++)
            CashFlowMonth(
              month: Month(year, number),
              summary: summaries[Month(year, number)] ?? MonthSummary.empty,
              isInProgress: Month(year, number) == currentMonth,
            ),
      ],
      incomeGroups: _groupsOf(
        yearTotals,
        categoriesById,
        isOnSide: (kind) => kind == CategoryGroupKind.income,
        amountOf: (total) => total.income - total.expense,
      ),
      expenseGroups: _groupsOf(
        yearTotals,
        categoriesById,
        isOnSide: (kind) =>
            kind == CategoryGroupKind.expense ||
            kind == CategoryGroupKind.investment,
        amountOf: (total) => total.expense - total.income,
      ),
      uncategorizedIncome: Money.sum([
        for (final total in yearTotals)
          if (total.categoryId == null) total.income,
      ]),
      uncategorizedExpense: Money.sum([
        for (final total in yearTotals)
          if (total.categoryId == null) total.expense,
      ]),
      holderIncomes: [
        for (final holder in holders)
          if (holder.isHolder)
            PersonYearIncome(
              person: holder,
              total: Money.sum([
                for (final income in yearIncomes)
                  if (income.personId == holder.id) income.income,
              ]),
            ),
      ],
      unassignedIncome: unassignedIncome.isZero ? null : unassignedIncome,
    );
  }

  final int year;

  /// É o ano de hoje: os números vão só até o mês atual.
  final bool isInProgress;

  /// De janeiro ao último mês do ano (dezembro, ou o mês de hoje).
  final List<CashFlowMonth> months;

  /// Entradas por classificação, da maior para a menor.
  final List<AnnualGroupTotal> incomeGroups;

  /// Saídas (gastos e investimentos) por classificação, da maior para a
  /// menor.
  final List<AnnualGroupTotal> expenseGroups;

  /// Entradas de lançamentos sem categoria.
  final Money uncategorizedIncome;

  /// Saídas de lançamentos sem categoria, positiva.
  final Money uncategorizedExpense;

  /// Uma linha por titular, na ordem do cadastro, mesmo sem renda.
  final List<PersonYearIncome> holderIncomes;

  /// Renda de lançamentos sem titular; `null` se não houve.
  final Money? unassignedIncome;

  Money get income => Money.sum(months.map((month) => month.income));

  /// Positiva.
  Money get expense => Money.sum(months.map((month) => month.expense));

  Money get net => income - expense;

  /// Parte das entradas do ano que sobrou (0,25 = 25%); negativa se
  /// gastaram mais do que entrou; `null` sem entradas.
  double? get savingsRate =>
      income.isPositive ? net.cents / income.cents : null;

  SavingsLevel? get savingsLevel {
    final rate = savingsRate;
    return rate == null ? null : SavingsLevel.of(rate);
  }

  /// Não houve entrada nem saída no ano.
  bool get isEmpty => months.every((month) => !month.hasMovement);

  /// Soma das categorias de entrada (sem as sem categoria).
  Money get categorizedIncome => _sumOf(incomeGroups);

  /// Soma das categorias de saída (sem as sem categoria).
  Money get categorizedExpense => _sumOf(expenseGroups);

  /// A renda total dos titulares (e de quem ficou sem titular) no ano.
  Money get holdersIncome => Money.sum([
    for (final row in holderIncomes) row.total,
    ?unassignedIncome,
  ]);

  /// Parte da renda dos titulares que vem de [total] (0,6 = 60%); `null`
  /// sem renda.
  double? incomeShareOf(Money total) {
    final all = holdersIncome;
    return all.isPositive ? total.cents / all.cents : null;
  }

  static Money _sumOf(List<AnnualGroupTotal> groups) =>
      Money.sum(groups.map((group) => group.total));

  static Map<Month, MonthSummary> _summariesByMonth(
    Iterable<CategoryMonthTotal> totals,
    Map<String, Category> categoriesById,
  ) {
    final summaries = <Month, MonthSummary>{};
    for (final total in totals) {
      final isNeutral = categoriesById[total.categoryId]?.isNeutral ?? false;
      if (isNeutral) continue;
      final current = summaries[total.month] ?? MonthSummary.empty;
      summaries[total.month] = MonthSummary(
        income: current.income + total.income,
        expense: current.expense + total.expense,
      );
    }
    return summaries;
  }

  static List<AnnualGroupTotal> _groupsOf(
    Iterable<CategoryMonthTotal> totals,
    Map<String, Category> categoriesById, {
    required bool Function(CategoryGroupKind kind) isOnSide,
    required Money Function(CategoryMonthTotal total) amountOf,
  }) {
    final amountByCategoryId = <String, Money>{};
    for (final total in totals) {
      final category = categoriesById[total.categoryId];
      if (category == null || !isOnSide(category.group.kind)) continue;
      amountByCategoryId.update(
        category.id,
        (sum) => sum + amountOf(total),
        ifAbsent: () => amountOf(total),
      );
    }

    final categoriesByGroupId = <String, List<AnnualCategoryTotal>>{};
    for (final MapEntry(key: categoryId, value: amount)
        in amountByCategoryId.entries) {
      if (!amount.isPositive) continue;
      final category = categoriesById[categoryId]!;
      categoriesByGroupId
          .putIfAbsent(category.group.id, () => [])
          .add(AnnualCategoryTotal(category: category, total: amount));
    }

    final groups = [
      for (final categories in categoriesByGroupId.values)
        AnnualGroupTotal._(
          group: categories.first.category.group,
          categories: categories..sort(_byTotalThenName),
        ),
    ]..sort(_groupsByTotalThenName);
    return groups;
  }

  static int _byTotalThenName(AnnualCategoryTotal a, AnnualCategoryTotal b) {
    final byTotal = b.total.compareTo(a.total);
    if (byTotal != 0) return byTotal;
    return normalizeForSearch(
      a.category.name,
    ).compareTo(normalizeForSearch(b.category.name));
  }

  static int _groupsByTotalThenName(AnnualGroupTotal a, AnnualGroupTotal b) {
    final byTotal = b.total.compareTo(a.total);
    if (byTotal != 0) return byTotal;
    return normalizeForSearch(
      a.group.name,
    ).compareTo(normalizeForSearch(b.group.name));
  }
}

/// O total de uma classificação no ano e o de cada categoria dentro dela.
final class AnnualGroupTotal {
  AnnualGroupTotal._({required this.group, required this.categories})
    : total = Money.sum(categories.map((category) => category.total));

  final CategoryGroup group;

  /// Da maior para a menor.
  final List<AnnualCategoryTotal> categories;

  final Money total;
}

/// O total de uma categoria no ano, positivo.
final class AnnualCategoryTotal {
  const AnnualCategoryTotal({required this.category, required this.total});

  final Category category;
  final Money total;
}

/// A renda de um titular no ano.
final class PersonYearIncome {
  const PersonYearIncome({required this.person, required this.total});

  final Person person;
  final Money total;
}
