import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';

/// Marcas do eixo de valores de um gráfico: de zero até um valor redondo
/// que cobre [largest], em [steps] passos de 1, 2, 2,5 ou 5 × potência de
/// dez (R$ 0, R$ 5.000, R$ 10.000…), para o eixo ser fácil de ler.
///
/// ```dart
/// axisTicks(const Money.fromCents(1234500)); // R$ 0 a R$ 20.000, de 5.000 em 5.000
/// ```
List<Money> axisTicks(Money largest, {int steps = 4}) {
  final stepCents = _roundStepCents(largest.cents / steps);
  return [
    for (var tick = 0; tick <= steps; tick++) Money.fromCents(tick * stepCents),
  ];
}

/// Passo redondo de pelo menos R$ 1, para valores pequenos não gerarem
/// marcas em centavos.
int _roundStepCents(double rawStepCents) {
  const minimumStepCents = 100;
  if (rawStepCents <= minimumStepCents) return minimumStepCents;
  final magnitude = math.pow(10, (math.log(rawStepCents) / math.ln10).floor());
  const roundFactors = [1, 2, 2.5, 5, 10];
  final factor = roundFactors.firstWhere(
    (factor) => factor * magnitude >= rawStepCents,
  );
  return (factor * magnitude).round();
}
