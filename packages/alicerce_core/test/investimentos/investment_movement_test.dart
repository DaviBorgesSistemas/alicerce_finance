import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

InvestmentMovement movement(MovementKind kind, int cents, {String? account}) =>
    InvestmentMovement(
      kind: kind,
      amount: Money.fromCents(cents),
      date: DateTime(2026, 12, 15),
      ledgerAccountId: account,
    );

void main() {
  const balance = Money.fromCents(1000000);

  test('aporte soma ao saldo', () {
    expect(
      movement(MovementKind.contribution, 250000).balanceAfter(balance),
      const Money.fromCents(1250000),
    );
  });

  test('resgate tira do saldo', () {
    expect(
      movement(MovementKind.withdrawal, 400000).balanceAfter(balance),
      const Money.fromCents(600000),
    );
  });

  test('atualização informa o novo saldo total', () {
    expect(
      movement(MovementKind.balanceUpdate, 1012345).balanceAfter(balance),
      const Money.fromCents(1012345),
    );
  });

  test('resgate maior que o saldo não vale', () {
    expect(
      movement(MovementKind.withdrawal, 1000001).problem(balance),
      'O resgate é maior que o saldo do ativo.',
    );
  });

  test('resgate de todo o saldo vale', () {
    expect(movement(MovementKind.withdrawal, 1000000).problem(balance), isNull);
  });

  test('aporte sem valor pede o valor', () {
    expect(
      movement(MovementKind.contribution, 0).problem(balance),
      'Informe o valor do aporte.',
    );
  });

  test('saldo atualizado para zero vale (o ativo foi zerado)', () {
    expect(movement(MovementKind.balanceUpdate, 0).problem(balance), isNull);
  });

  test('só aporte e resgate com conta escolhida vão para o extrato', () {
    expect(
      movement(
        MovementKind.contribution,
        100,
        account: 'a',
      ).registersTransaction,
      isTrue,
    );
    expect(
      movement(MovementKind.contribution, 100).registersTransaction,
      isFalse,
    );
    expect(
      movement(
        MovementKind.balanceUpdate,
        100,
        account: 'a',
      ).registersTransaction,
      isFalse,
    );
  });
}
