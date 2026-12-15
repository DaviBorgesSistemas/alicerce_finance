import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  final december = Month(2026, 12);
  final categories = [salario, mercado, alimentacao, fatura, tesouro];

  BudgetHistory historyOf(Map<String, BudgetValues> valuesByCategoryId) =>
      BudgetHistory([
        for (final MapEntry(key: categoryId, value: values)
            in valuesByCategoryId.entries)
          BudgetEntry(
            categoryId: categoryId,
            effectiveMonth: Month(2026, 1),
            values: values,
          ),
      ]);

  List<CategoryGoal> goalsOf({
    required Map<String, BudgetValues> plan,
    Map<String, Money> spending = const {},
    PlanPeriod period = PlanPeriod.monthly,
    GoalSort sort = GoalSort.average,
  }) => buildCategoryGoals(
    categories: categories,
    history: historyOf(plan),
    spending: spending,
    month: december,
    period: period,
    sort: sort,
  );

  test('só entram gastos e investimentos com plano ou com gasto', () {
    final goals = goalsOf(
      plan: {salario.id: values(800000, 800000), tesouro.id: values(0, 50000)},
      spending: {mercado.id: const Money.fromCents(45990)},
    );

    expect(
      [for (final goal in goals) goal.category.name],
      ['Mercado', 'Tesouro Direto'],
    );
  });

  test('dentro da meta: mostra quanto ainda resta', () {
    final goal = goalsOf(
      plan: {mercado.id: values(150000, 120000)},
      spending: {mercado.id: const Money.fromCents(45990)},
    ).single;

    expect(goal.status, GoalStatus.withinGoal);
    expect(goal.remaining, const Money.fromCents(74010));
    expect(goal.excess, Money.zero);
  });

  test('passou da meta: resta zero e mostra o excesso', () {
    final goal = goalsOf(
      plan: {mercado.id: values(150000, 120000)},
      spending: {mercado.id: const Money.fromCents(131000)},
    ).single;

    expect(goal.status, GoalStatus.overGoal);
    expect(goal.remaining, Money.zero);
    expect(goal.excess, const Money.fromCents(11000));
  });

  test('gasto sem meta fica como "sem meta", não como estouro', () {
    final goal = goalsOf(
      plan: const {},
      spending: {mercado.id: const Money.fromCents(45990)},
    ).single;

    expect(goal.status, GoalStatus.noGoal);
  });

  test('a média fica riscada só quando a meta é menor que ela', () {
    final goals = goalsOf(
      plan: {
        mercado.id: values(150000, 120000),
        alimentacao.id: values(80000, 80000),
      },
    );

    expect(goals[0].isAverageStruck, isTrue);
    expect(goals[1].isAverageStruck, isFalse);
  });

  test('estorno maior que o gasto conta como zero', () {
    final goal = goalsOf(
      plan: {mercado.id: values(150000, 120000)},
      spending: {mercado.id: const Money.fromCents(-2000)},
    ).single;

    expect(goal.spent, Money.zero);
  });

  test('no ano, média e meta são a soma dos 12 meses', () {
    final goal = goalsOf(
      plan: {mercado.id: values(150000, 120000)},
      period: PlanPeriod.annual,
    ).single;

    expect(goal.average, const Money.fromCents(1800000));
    expect(goal.goal, const Money.fromCents(1440000));
  });

  group('ordenação', () {
    final plan = {
      mercado.id: values(150000, 100000),
      alimentacao.id: values(80000, 120000),
      tesouro.id: values(100000, 50000),
    };
    final spending = {
      mercado.id: const Money.fromCents(10000),
      alimentacao.id: const Money.fromCents(90000),
      tesouro.id: const Money.fromCents(50000),
    };
    List<String> namesSortedBy(GoalSort sort) => [
      for (final goal in goalsOf(plan: plan, spending: spending, sort: sort))
        goal.category.name,
    ];

    test('maior média', () {
      expect(namesSortedBy(GoalSort.average), [
        'Mercado',
        'Tesouro Direto',
        'Alimentação',
      ]);
    });

    test('maior meta', () {
      expect(namesSortedBy(GoalSort.goal), [
        'Alimentação',
        'Mercado',
        'Tesouro Direto',
      ]);
    });

    test('maior gasto', () {
      expect(namesSortedBy(GoalSort.spent), [
        'Alimentação',
        'Tesouro Direto',
        'Mercado',
      ]);
    });

    test('nome, sem diferenciar acentos', () {
      expect(namesSortedBy(GoalSort.name), [
        'Alimentação',
        'Mercado',
        'Tesouro Direto',
      ]);
    });
  });

  group('mostAdvancedGoals', () {
    CategoryGoal goalOf(
      Category category, {
      required int goal,
      required int spent,
    }) => CategoryGoal(
      category: category,
      average: Money.fromCents(goal),
      goal: Money.fromCents(goal),
      spent: Money.fromCents(spent),
    );

    test(
      'ordena pela fração gasta da meta, a mais perto de estourar antes',
      () {
        final goals = mostAdvancedGoals([
          goalOf(mercado, goal: 120000, spent: 45990),
          goalOf(alimentacao, goal: 40000, spent: 51000),
        ]);

        expect(
          [for (final goal in goals) goal.category.name],
          ['Alimentação', 'Mercado'],
        );
      },
    );

    test('deixa fora investimento, meta zerada e categoria sem gasto', () {
      final goals = mostAdvancedGoals([
        goalOf(tesouro, goal: 100000, spent: 100000),
        goalOf(mercado, goal: 0, spent: 45990),
        goalOf(alimentacao, goal: 40000, spent: 0),
      ]);

      expect(goals, isEmpty);
    });

    test('para no limite pedido', () {
      final goals = mostAdvancedGoals([
        goalOf(mercado, goal: 120000, spent: 45990),
        goalOf(alimentacao, goal: 40000, spent: 51000),
      ], limit: 1);

      expect(goals.single.category, alimentacao);
    });
  });
}
