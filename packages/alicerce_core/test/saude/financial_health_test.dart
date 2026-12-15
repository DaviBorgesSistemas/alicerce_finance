import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import '../plano/plano_fixtures.dart';

void main() {
  const dividas = CategoryGroup(
    id: 'g-dividas',
    code: 'dividas',
    name: 'Dívidas',
    kind: CategoryGroupKind.expense,
    colorHex: '#c2577a',
  );
  const emprestimo = Category(
    id: 'c-dividas',
    name: 'Dívidas e empréstimos',
    group: dividas,
  );
  final categories = [salario, mercado, emprestimo, tesouro, fatura];

  FinancialHealth assess(
    Map<String, BudgetValues> plan, {
    int uncategorizedThisMonth = 0,
  }) => FinancialHealth.assess(
    plan: PlanSummary.of(categories, plan),
    uncategorizedThisMonth: uncategorizedThisMonth,
  );

  ScoredPillar monthControlOf(FinancialHealth health) =>
      health.pillars.first as ScoredPillar;

  group('controle do mês', () {
    test('gastando até 80% da renda e sem dívidas, a nota é 100', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 100);
      expect(pillar.hasAlert, isFalse);
      expect(
        (pillar.messages.single as SpendingWithinIncome).spendingRatio,
        closeTo(0.7, 0.0001),
      );
    });

    test('gastando 110% da renda, perde metade da parte do gasto', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(1100000, 1000000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 65);
      expect(
        (pillar.messages.first as SpendingAboveIncome).excessRatio,
        closeTo(0.1, 0.0001),
      );
      expect(pillar.hasAlert, isTrue);
    });

    test('dívidas acima de 10% dos gastos tiram nota e avisam', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(600000, 600000),
        emprestimo.id: values(200000, 200000),
      });

      final pillar = monthControlOf(health);
      expect(pillar.score, 82);
      expect(
        pillar.messages.whereType<HighDebtShare>().single.share,
        closeTo(0.25, 0.0001),
      );
    });

    test('investimento conta como gasto, como nos KPIs do plano', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(800000, 800000),
        tesouro.id: values(300000, 300000),
      });

      expect(monthControlOf(health).score, 65);
    });

    test('gasto a partir de 140% e dívidas a partir de 35% zeram a nota', () {
      final health = assess({
        salario.id: values(500000, 500000),
        mercado.id: values(400000, 400000),
        emprestimo.id: values(300000, 300000),
      });

      expect(monthControlOf(health).score, 0);
    });

    test('lançamentos sem categoria no mês viram um aviso', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(700000, 700000),
      }, uncategorizedThisMonth: 12);

      final pillar = monthControlOf(health);
      expect(
        pillar.messages.whereType<UncategorizedTransactions>().single.count,
        12,
      );
      expect(pillar.score, 100);
      expect(pillar.hasAlert, isTrue);
    });

    test('sem renda no plano, não dá nota, mas mantém o aviso', () {
      final health = assess({
        mercado.id: values(700000, 700000),
      }, uncategorizedThisMonth: 3);

      final pillar = health.pillars.first as PillarNeedsPlanIncome;
      expect(
        pillar.messages.single,
        isA<UncategorizedTransactions>().having(
          (message) => message.count,
          'count',
          3,
        ),
      );
      expect(health.overallScore, isNull);
    });
  });

  group('nota geral', () {
    test('os pilares da Fase 3 ficam fora da média', () {
      final health = assess({
        salario.id: values(1000000, 1000000),
        mercado.id: values(600000, 600000),
        emprestimo.id: values(200000, 200000),
      });

      expect(health.overallScore, 82);
      expect(health.scoredPillarCount, 1);
      expect(
        [for (final pillar in health.pillars) pillar.pillar],
        [
          HealthPillar.monthControl,
          HealthPillar.wealthSolidity,
          HealthPillar.independence,
          HealthPillar.reservesAndGoals,
        ],
      );
      expect(
        health.pillars.skip(1),
        everyElement(isA<PillarNotYetAvailable>()),
      );
    });

    test('média arredondada de mais de um pilar com nota', () {
      const health = FinancialHealth([
        ScoredPillar(HealthPillar.monthControl, score: 82, messages: []),
        ScoredPillar(HealthPillar.wealthSolidity, score: 45, messages: []),
        PillarNotYetAvailable(HealthPillar.independence),
      ]);

      expect(health.overallScore, 64);
    });
  });

  test('faixas da nota', () {
    expect(HealthZone.of(0), HealthZone.critical);
    expect(HealthZone.of(24), HealthZone.critical);
    expect(HealthZone.of(25), HealthZone.atRisk);
    expect(HealthZone.of(44), HealthZone.atRisk);
    expect(HealthZone.of(45), HealthZone.attention);
    expect(HealthZone.of(65), HealthZone.healthy);
    expect(HealthZone.of(84), HealthZone.healthy);
    expect(HealthZone.of(85), HealthZone.excellent);
    expect(HealthZone.of(100), HealthZone.excellent);
  });
}
