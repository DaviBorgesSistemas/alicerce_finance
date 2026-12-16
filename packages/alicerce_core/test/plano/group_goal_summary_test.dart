import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  CategoryGoal goalOf(
    Category category, {
    required int goalCents,
    required int spentCents,
  }) => CategoryGoal(
    category: category,
    average: Money.fromCents(goalCents),
    goal: Money.fromCents(goalCents),
    spent: Money.fromCents(spentCents),
  );

  test(
    'soma meta e gasto das categorias e diz quanto resta na classificação',
    () {
      final summaries = summarizeGoalsByGroup(
        [
          goalOf(mercado, goalCents: 150000, spentCents: 120000),
          goalOf(alimentacao, goalCents: 50000, spentCents: 20000),
        ],
        groupOrder: [obrigatorias],
      );

      final mandatory = summaries.single;
      expect(mandatory.goal, const Money.fromCents(200000));
      expect(mandatory.spent, const Money.fromCents(140000));
      expect(mandatory.balance, const Money.fromCents(60000));
      expect(mandatory.status, GoalStatus.withinGoal);
    },
  );

  test('passou da meta: o restante fica negativo', () {
    final summaries = summarizeGoalsByGroup(
      [goalOf(mercado, goalCents: 100000, spentCents: 130000)],
      groupOrder: [obrigatorias],
    );

    expect(summaries.single.balance, const Money.fromCents(-30000));
    expect(summaries.single.status, GoalStatus.overGoal);
  });

  test(
    'gasto de categoria sem meta também entra na conta da classificação',
    () {
      final summaries = summarizeGoalsByGroup(
        [
          goalOf(mercado, goalCents: 100000, spentCents: 40000),
          goalOf(alimentacao, goalCents: 0, spentCents: 25000),
        ],
        groupOrder: [obrigatorias],
      );

      expect(summaries.single.balance, const Money.fromCents(35000));
    },
  );

  test('classificação sem meta nem gasto some e a ordem vem de fora', () {
    final summaries = summarizeGoalsByGroup(
      [
        goalOf(tesouro, goalCents: 50000, spentCents: 0),
        goalOf(mercado, goalCents: 100000, spentCents: 10000),
      ],
      groupOrder: [renda, obrigatorias, tesouro.group],
    );

    expect(
      [for (final summary in summaries) summary.group.name],
      ['Despesas obrigatórias', tesouro.group.name],
    );
  });

  test('as categorias da classificação vêm do maior gasto para o menor', () {
    final summaries = summarizeGoalsByGroup(
      [
        goalOf(alimentacao, goalCents: 50000, spentCents: 20000),
        goalOf(mercado, goalCents: 150000, spentCents: 120000),
      ],
      groupOrder: [obrigatorias],
    );

    expect(
      [for (final goal in summaries.single.categories) goal.category.name],
      ['Mercado', 'Alimentação'],
    );
  });

  test('sem meta em nenhuma categoria, o status é sem meta', () {
    final summaries = summarizeGoalsByGroup(
      [goalOf(mercado, goalCents: 0, spentCents: 5000)],
      groupOrder: [obrigatorias],
    );

    expect(summaries.single.status, GoalStatus.noGoal);
  });
}
