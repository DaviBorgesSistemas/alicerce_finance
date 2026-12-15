import '../shared/money.dart';
import '../shared/month.dart';

/// Período das metas na tela Plano: um mês ou o ano inteiro do mês.
enum PlanPeriod {
  monthly,
  annual;

  /// Meses do período que contém [month]: ele mesmo, ou janeiro a dezembro
  /// do ano dele.
  List<Month> monthsAround(Month month) => switch (this) {
    PlanPeriod.monthly => [month],
    PlanPeriod.annual => [
      for (var number = 1; number <= 12; number++) Month(month.year, number),
    ],
  };

  /// Valor mensal convertido para este período.
  Money fromMonthly(Money monthly) => switch (this) {
    PlanPeriod.monthly => monthly,
    PlanPeriod.annual => monthly * 12,
  };

  /// Valor deste período convertido para mensal, arredondado ao centavo
  /// (meio centavo para cima): R$ 1.000,00 no ano = R$ 83,33 por mês.
  Money toMonthly(Money value) => switch (this) {
    PlanPeriod.monthly => value,
    PlanPeriod.annual => Money.fromCents((value.cents * 2 + 12) ~/ 24),
  };
}
