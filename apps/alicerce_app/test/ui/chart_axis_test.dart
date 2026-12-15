import 'package:alicerce_app/ui/chart_axis.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<int> ticksInReais(int largestCents, {int lowestCents = 0}) => [
    for (final tick in axisTicks(
      Money.fromCents(largestCents),
      lowest: Money.fromCents(lowestCents),
    ))
      tick.cents ~/ 100,
  ];

  test('o eixo vai de zero a um valor redondo que cobre o maior', () {
    expect(ticksInReais(1234500), [0, 5000, 10000, 15000, 20000]);
  });

  test('renda de R\$ 15.006,99 usa passos de R\$ 5.000', () {
    expect(ticksInReais(1500699), [0, 5000, 10000, 15000, 20000]);
  });

  test('passo de 2,5 quando cabe', () {
    expect(ticksInReais(900000), [0, 2500, 5000, 7500, 10000]);
  });

  test('valor exato numa marca não sobe para a próxima', () {
    expect(ticksInReais(800000), [0, 2000, 4000, 6000, 8000]);
  });

  test('valores pequenos ou zero ficam em passos de R\$ 1', () {
    expect(ticksInReais(0), [0, 1, 2, 3, 4]);
    expect(ticksInReais(250), [0, 1, 2, 3, 4]);
  });

  test('resultado negativo desce o eixo abaixo de zero, mantendo o zero', () {
    expect(ticksInReais(1200000, lowestCents: -300000), [
      -5000,
      0,
      5000,
      10000,
      15000,
    ]);
  });

  test('com negativo, o eixo para na marca que cobre o maior', () {
    expect(ticksInReais(1690000, lowestCents: -440000), [
      -10000,
      0,
      10000,
      20000,
    ]);
  });

  test('negativo pequeno ganha uma marca só abaixo de zero', () {
    expect(ticksInReais(800000, lowestCents: -10000), [
      -2500,
      0,
      2500,
      5000,
      7500,
      10000,
    ]);
  });
}
