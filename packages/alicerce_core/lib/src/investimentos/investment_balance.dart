import '../shared/money.dart';

/// O saldo de um ativo num dia: um ponto do histórico de saldos.
final class InvestmentBalance {
  const InvestmentBalance({
    required this.investmentId,
    required this.date,
    required this.balance,
  });

  final String investmentId;

  /// Só o dia, sem hora.
  final DateTime date;
  final Money balance;
}
