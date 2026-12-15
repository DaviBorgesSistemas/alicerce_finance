import '../shared/money.dart';

/// O que aconteceu com o dinheiro de um ativo.
enum MovementKind {
  /// Dinheiro que saiu da conta e entrou no ativo.
  contribution,

  /// Dinheiro que saiu do ativo e voltou para a conta.
  withdrawal,

  /// O rendimento: a família informa o novo saldo total.
  balanceUpdate,
}

/// Um aporte, um resgate ou uma atualização de saldo de um ativo ("Movimentar").
final class InvestmentMovement {
  const InvestmentMovement({
    required this.kind,
    required this.amount,
    required this.date,
    this.ledgerAccountId,
  });

  final MovementKind kind;

  /// Aporte e resgate: o valor movimentado. Atualização: o novo saldo total.
  final Money amount;

  /// Data do aporte ou do resgate, usada no lançamento do extrato.
  final DateTime date;

  /// Conta de onde o aporte saiu ou para onde o resgate foi. Informada, vira
  /// um lançamento no extrato; vazia, só o saldo do ativo muda.
  final String? ledgerAccountId;

  /// Só aporte e resgate têm o que lançar no extrato.
  bool get registersTransaction =>
      kind != MovementKind.balanceUpdate && ledgerAccountId != null;

  /// O saldo do ativo depois do movimento.
  Money balanceAfter(Money currentBalance) => switch (kind) {
    MovementKind.contribution => currentBalance + amount,
    MovementKind.withdrawal => currentBalance - amount,
    MovementKind.balanceUpdate => amount,
  };

  /// O problema que impede registrar, pronto para a tela, ou `null` se o
  /// movimento vale para um ativo com [currentBalance].
  String? problem(Money currentBalance) {
    switch (kind) {
      case MovementKind.contribution:
        return amount.isPositive ? null : 'Informe o valor do aporte.';
      case MovementKind.withdrawal:
        if (!amount.isPositive) return 'Informe o valor do resgate.';
        if (amount > currentBalance) {
          return 'O resgate é maior que o saldo do ativo.';
        }
        return null;
      case MovementKind.balanceUpdate:
        return amount.isNegative ? 'O saldo não pode ser negativo.' : null;
    }
  }
}
