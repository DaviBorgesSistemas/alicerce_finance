import 'dart:math' as math;

import '../shared/money.dart';
import 'retirement_plan.dart';

/// Patrimônio de uma idade, nas três curvas do gráfico (FUT-03).
final class RetirementPoint {
  const RetirementPoint({
    required this.age,
    required this.projected,
    required this.principal,
    required this.ideal,
    required this.projectedSigned,
    required this.principalSigned,
    required this.idealSigned,
  });

  final int age;

  /// Patrimônio total com o investimento mensal que a família informou. Nunca
  /// negativo: depois que os saques esgotam o patrimônio, vale zero.
  final Money projected;

  /// Só o que foi investido, sem os juros. Nunca negativo.
  final Money principal;

  /// Patrimônio de quem investisse o valor necessário por mês. Nunca negativo.
  final Money ideal;

  /// Os mesmos valores sem o piso de zero: quanto os saques passaram do que
  /// havia (FUT-07, chave "Negativos" do gráfico).
  final Money projectedSigned;
  final Money principalSigned;
  final Money idealSigned;
}

/// O resultado do simulador de independência financeira (FUT-02).
final class RetirementProjection {
  const RetirementProjection({
    required this.plan,
    required this.currentAge,
    required this.requiredCapital,
    required this.requiredMonthlyContribution,
    required this.points,
    required this.projectedAtRetirement,
  });

  final RetirementPlan plan;
  final int currentAge;

  /// Quanto precisa estar acumulado na idade de aposentadoria para sacar a
  /// renda mensal até o fim da expectativa de vida.
  final Money requiredCapital;

  /// Quanto investir por mês, a partir de hoje, para chegar a
  /// [requiredCapital]; zero se o patrimônio atual já basta.
  final Money requiredMonthlyContribution;

  /// Um ponto por idade, de [currentAge] até alguns anos depois do fim da
  /// expectativa de vida.
  final List<RetirementPoint> points;

  /// Patrimônio na idade de aposentadoria com o investimento mensal informado.
  final Money projectedAtRetirement;

  /// A meta tem valor: a família informou uma renda maior que as outras
  /// fontes. Sem isso não há o que comparar.
  bool get hasGoal => requiredCapital.isPositive;

  /// Quanto do capital necessário o patrimônio projetado cobre (1 = tudo).
  /// Zero se não há meta.
  double get fundedRatio =>
      hasGoal ? projectedAtRetirement.cents / requiredCapital.cents : 0;

  bool get isFunded => hasGoal && projectedAtRetirement >= requiredCapital;

  /// A primeira idade, depois da aposentadoria, em que o patrimônio projetado
  /// acaba; `null` se ele dura até o fim do gráfico.
  int? get depletionAge {
    for (final point in points) {
      if (point.age > plan.retireAge && point.projectedSigned.isNegative) {
        return point.age;
      }
    }
    return null;
  }
}

/// Anos que o gráfico mostra depois do fim da expectativa de vida.
const _yearsShownAfterLifeExpectancy = 5;

/// Anos que o gráfico mostra depois da aposentadoria, no mínimo.
const _minYearsShownAfterRetirement = 10;

const _monthsPerYear = 12;

/// Projeta o patrimônio da família até a aposentadoria e depois dela.
///
/// [investedToday] é o total investido hoje e [currentAge], a idade da pessoa
/// de referência. Quem já passou da idade de aposentadoria só saca.
///
/// A conta usa juros compostos em `double` e arredonda para centavos uma vez,
/// no fim de cada valor (ADR 0003: dinheiro só vira `double` dentro de uma
/// conta, nunca fica guardado assim).
RetirementProjection simulateRetirement({
  required RetirementPlan plan,
  required int currentAge,
  required Money investedToday,
}) {
  final monthlyRate = _monthlyRateOf(plan.realRateBp);
  final monthsToRetire = math.max(
    0,
    (plan.retireAge - currentAge) * _monthsPerYear,
  );
  final monthsOfWithdrawal = math.max(
    1,
    (plan.lifeExpectancy - plan.retireAge) * _monthsPerYear,
  );
  final withdrawal = plan.monthlyWithdrawal.cents.toDouble();
  final startingBalance = investedToday.cents.toDouble();

  final requiredCapital = _presentValueOfWithdrawals(
    withdrawal: withdrawal,
    months: monthsOfWithdrawal,
    monthlyRate: monthlyRate,
  );
  final requiredMonthly = _monthlyContributionToReach(
    target: requiredCapital,
    startingBalance: startingBalance,
    months: monthsToRetire,
    monthlyRate: monthlyRate,
  );

  final points = _yearlyPoints(
    plan: plan,
    currentAge: currentAge,
    monthsToRetire: monthsToRetire,
    monthlyRate: monthlyRate,
    withdrawal: withdrawal,
    startingBalance: startingBalance,
    requiredMonthly: requiredMonthly,
  );
  final atRetirement = points.firstWhere(
    (point) => point.age == plan.retireAge,
    orElse: () => points.last,
  );

  return RetirementProjection(
    plan: plan,
    currentAge: currentAge,
    requiredCapital: _toMoney(requiredCapital),
    requiredMonthlyContribution: _toMoney(requiredMonthly),
    points: points,
    projectedAtRetirement: atRetirement.projected,
  );
}

/// Taxa mensal equivalente à rentabilidade real anual.
double _monthlyRateOf(int annualRateBp) =>
    math.pow(1 + annualRateBp / 10000, 1 / _monthsPerYear).toDouble() - 1;

/// Valor presente dos saques mensais: quanto guardar na aposentadoria para
/// sacar [withdrawal] por [months] meses.
double _presentValueOfWithdrawals({
  required double withdrawal,
  required int months,
  required double monthlyRate,
}) {
  if (monthlyRate == 0) return withdrawal * months;
  return withdrawal * (1 - math.pow(1 + monthlyRate, -months)) / monthlyRate;
}

/// Aporte mensal que leva [startingBalance] a [target] em [months] meses.
/// Zero se o saldo atual já chega lá sozinho ou se a aposentadoria é agora.
double _monthlyContributionToReach({
  required double target,
  required double startingBalance,
  required int months,
  required double monthlyRate,
}) {
  if (months == 0) return 0;
  final growth = math.pow(1 + monthlyRate, months).toDouble();
  // Sem juros a conta é só dividir o que falta pelos meses.
  final missing = target - startingBalance * growth;
  final contribution = monthlyRate == 0
      ? (target - startingBalance) / months
      : missing * monthlyRate / (growth - 1);
  return math.max(0, contribution);
}

List<RetirementPoint> _yearlyPoints({
  required RetirementPlan plan,
  required int currentAge,
  required int monthsToRetire,
  required double monthlyRate,
  required double withdrawal,
  required double startingBalance,
  required double requiredMonthly,
}) {
  final lastAge = math.max(
    plan.lifeExpectancy + _yearsShownAfterLifeExpectancy,
    plan.retireAge + _minYearsShownAfterRetirement,
  );
  final contribution = plan.monthlyContribution.cents.toDouble();
  var projected = startingBalance;
  var principal = startingBalance;
  var ideal = startingBalance;

  // Quem já passou da última idade do gráfico ainda ganha o ponto de hoje.
  final lastMonth = math.max(0, (lastAge - currentAge) * _monthsPerYear);
  final points = <RetirementPoint>[];
  for (var month = 0; month <= lastMonth; month++) {
    if (month % _monthsPerYear == 0) {
      points.add(
        RetirementPoint(
          age: currentAge + month ~/ _monthsPerYear,
          projected: _toMoney(math.max(0, projected)),
          principal: _toMoney(math.max(0, principal)),
          ideal: _toMoney(math.max(0, ideal)),
          projectedSigned: _toMoney(projected),
          principalSigned: _toMoney(principal),
          idealSigned: _toMoney(ideal),
        ),
      );
    }
    final isAccumulating = month < monthsToRetire;
    projected =
        projected * (1 + monthlyRate) +
        (isAccumulating ? contribution : -withdrawal);
    principal += isAccumulating ? contribution : -withdrawal;
    ideal =
        ideal * (1 + monthlyRate) +
        (isAccumulating ? requiredMonthly : -withdrawal);
  }
  return points;
}

/// Único ponto de arredondamento: do `double` da conta para centavos.
Money _toMoney(double cents) => Money.fromCents(cents.round());
