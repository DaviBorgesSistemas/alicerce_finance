import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

/// A família de exemplo do protótipo: 38 anos, aposenta aos 65, vive até 95,
/// quer R$ 12.000,00 por mês e espera 4% ao ano acima da inflação.
const prototypePlan = RetirementPlan(desiredIncome: Money.fromCents(1200000));

RetirementProjection simulate(
  RetirementPlan plan, {
  int currentAge = 38,
  int investedCents = 0,
}) => simulateRetirement(
  plan: plan,
  currentAge: currentAge,
  investedToday: Money.fromCents(investedCents),
);

void main() {
  group('capital necessário', () {
    test('é o valor presente dos saques até a expectativa de vida', () {
      // 12.000,00 por mês durante 360 meses, a 4% ao ano real.
      final monthlyRate = math.pow(1.04, 1 / 12) - 1;
      final expectedReais =
          12000 * (1 - math.pow(1 + monthlyRate, -360)) / monthlyRate;

      final projection = simulate(prototypePlan);

      expect(projection.requiredCapital.cents, (expectedReais * 100).round());
      // Conferência à mão: cerca de R$ 2,5 milhões.
      expect(
        projection.requiredCapital.cents,
        inInclusiveRange(253000000, 254000000),
      );
    });

    test('outras fontes de renda reduzem o que precisa ser sacado', () {
      final withRent = prototypePlan.copyWith(
        otherIncome: const Money.fromCents(200000),
      );

      final projection = simulate(withRent);

      expect(withRent.monthlyWithdrawal, const Money.fromCents(1000000));
      expect(
        projection.requiredCapital.cents,
        lessThan(simulate(prototypePlan).requiredCapital.cents),
      );
    });

    test('sem juros, é a soma simples dos saques', () {
      final noInterest = prototypePlan.copyWith(realRateBp: 0);

      final projection = simulate(noInterest);

      // 360 meses × R$ 12.000,00.
      expect(projection.requiredCapital, const Money.fromCents(432000000));
    });

    test('renda de outras fontes maior que a desejada não pede capital', () {
      final plan = prototypePlan.copyWith(
        otherIncome: const Money.fromCents(1500000),
      );

      final projection = simulate(plan);

      expect(projection.hasGoal, isFalse);
      expect(projection.requiredCapital, Money.zero);
      expect(projection.requiredMonthlyContribution, Money.zero);
      expect(projection.fundedRatio, 0);
    });
  });

  group('aporte mensal necessário', () {
    test('investir o aporte necessário faz o patrimônio chegar ao capital', () {
      final needed = simulate(prototypePlan, investedCents: 5000000);
      final plan = prototypePlan.copyWith(
        monthlyContribution: needed.requiredMonthlyContribution,
      );

      final projection = simulate(plan, investedCents: 5000000);

      expect(needed.requiredMonthlyContribution.isPositive, isTrue);
      // Diferença de arredondamento: menos de R$ 5,00 em milhões.
      expect(
        (projection.projectedAtRetirement - projection.requiredCapital)
            .abs()
            .cents,
        lessThan(500),
      );
      expect(projection.isFunded || projection.fundedRatio > 0.9999, isTrue);
    });

    test('sem juros, é o que falta dividido pelos meses até aposentar', () {
      final noInterest = prototypePlan.copyWith(realRateBp: 0);

      final projection = simulate(noInterest, investedCents: 100000000);

      // Faltam R$ 3.320.000,00 em 324 meses (27 anos).
      expect(
        projection.requiredMonthlyContribution.cents,
        (332000000 / 324).round(),
      );
    });

    test('patrimônio que já basta não pede aporte', () {
      final projection = simulate(prototypePlan, investedCents: 400000000);

      expect(projection.requiredMonthlyContribution, Money.zero);
    });

    test('quem já está na idade de aposentar não tem aporte a fazer', () {
      final projection = simulate(prototypePlan, currentAge: 65);

      expect(projection.requiredMonthlyContribution, Money.zero);
    });
  });

  group('projeção por idade', () {
    test('começa na idade de hoje com o que já está investido', () {
      final projection = simulate(prototypePlan, investedCents: 5000000);

      expect(projection.points.first.age, 38);
      expect(projection.points.first.projected, const Money.fromCents(5000000));
      expect(projection.points.first.principal, const Money.fromCents(5000000));
    });

    test('vai até cinco anos depois da expectativa de vida', () {
      final projection = simulate(prototypePlan);

      expect(projection.points.last.age, 100);
    });

    test('o principal soma só os aportes, sem juros', () {
      final plan = prototypePlan.copyWith(
        monthlyContribution: const Money.fromCents(100000),
      );

      final projection = simulate(plan);

      final atRetirement = projection.points.firstWhere((p) => p.age == 65);
      // 27 anos × 12 meses × R$ 1.000,00.
      expect(atRetirement.principal, const Money.fromCents(32400000));
      expect(atRetirement.projected > atRetirement.principal, isTrue);
      expect(projection.projectedAtRetirement, atRetirement.projected);
    });

    test('o patrimônio nunca fica negativo depois de esgotar', () {
      final projection = simulate(prototypePlan);

      expect(
        projection.points.every((point) => !point.projected.isNegative),
        isTrue,
      );
      expect(projection.points.last.projected, Money.zero);
    });

    test(
      'sem o piso de zero, os saques além do patrimônio aparecem negativos',
      () {
        final projection = simulate(prototypePlan);

        expect(projection.points.last.projectedSigned.isNegative, isTrue);
        expect(projection.points.last.projected, Money.zero);
        // Enquanto há patrimônio, o valor com e sem piso é o mesmo.
        final atRetirement = projection.points.firstWhere((p) => p.age == 65);
        expect(atRetirement.projectedSigned, atRetirement.projected);
      },
    );

    test('diz em que idade o patrimônio projetado acaba', () {
      final projection = simulate(prototypePlan);

      final depletionAge = projection.depletionAge;
      expect(depletionAge, isNotNull);
      expect(depletionAge, greaterThan(65));
      final before = projection.points.firstWhere(
        (point) => point.age == depletionAge! - 1,
      );
      expect(before.projectedSigned.isNegative, isFalse);
    });

    test(
      'patrimônio que dura até o fim do gráfico não tem idade de esgotamento',
      () {
        final plan = prototypePlan.copyWith(
          desiredIncome: const Money.fromCents(100000),
          monthlyContribution: const Money.fromCents(500000),
        );

        expect(simulate(plan).depletionAge, isNull);
      },
    );

    test(
      'quem passou da última idade do gráfico ainda tem o ponto de hoje',
      () {
        final projection = simulate(prototypePlan, currentAge: 110);

        expect(projection.points.single.age, 110);
      },
    );
  });

  group('RetirementPlan', () {
    test('o plano padrão é válido', () {
      expect(RetirementPlan.defaults.isValid, isTrue);
      expect(RetirementPlan.defaults.retireAge, 65);
      expect(RetirementPlan.defaults.lifeExpectancy, 95);
      expect(RetirementPlan.defaults.realRateBp, 400);
    });

    test('expectativa de vida menor que a idade de aposentar não salva', () {
      final plan = RetirementPlan.defaults.copyWith(
        retireAge: 70,
        lifeExpectancy: 70,
      );

      expect(plan.problems().keys, [RetirementField.lifeExpectancy]);
    });

    test('valores negativos e rentabilidade fora do limite não salvam', () {
      final plan = RetirementPlan.defaults.copyWith(
        desiredIncome: const Money.fromCents(-1),
        otherIncome: const Money.fromCents(-1),
        monthlyContribution: const Money.fromCents(-1),
        realRateBp: 2500,
      );

      expect(plan.problems().keys.toSet(), {
        RetirementField.desiredIncome,
        RetirementField.otherIncome,
        RetirementField.monthlyContribution,
        RetirementField.realRate,
      });
    });
  });

  group('Person', () {
    final today = DateTime(2026, 12, 15);

    test('a idade conta anos completos', () {
      final beforeBirthday = Person(
        id: 'a',
        name: 'Ana',
        kind: PersonKind.holder,
        birthDate: DateTime(1988, 12, 16),
      );
      final onBirthday = Person(
        id: 'b',
        name: 'Davi',
        kind: PersonKind.holder,
        birthDate: DateTime(1988, 12, 15),
      );

      expect(beforeBirthday.ageOn(today), 37);
      expect(onBirthday.ageOn(today), 38);
    });

    test('sem data de nascimento não há idade', () {
      const person = Person(id: 'a', name: 'Ana', kind: PersonKind.holder);

      expect(person.ageOn(today), isNull);
    });

    test('data no futuro ou de mais de 120 anos atrás não serve', () {
      expect(Person.birthDateProblem(DateTime(2027, 1, 1), today), isNotNull);
      expect(Person.birthDateProblem(DateTime(1900, 1, 1), today), isNotNull);
      expect(Person.birthDateProblem(DateTime(1988, 12, 15), today), isNull);
    });
  });
}
