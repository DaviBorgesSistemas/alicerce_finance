import '../shared/money.dart';
import 'agenda_event.dart';

/// Quanto ainda vai sair e entrar nas contas num período, e com quanto as
/// contas devem terminar (os indicadores da Agenda).
///
/// Só contam os eventos que mexem nas contas ([AgendaEvent.movesAccounts]):
/// faturas a pagar e previstos em conta. Uma compra prevista no cartão já
/// vai estar na fatura que vence depois.
final class CashOutlook {
  factory CashOutlook.of(
    Iterable<AgendaEvent> events, {
    required Money accountsBalance,
  }) {
    var toPay = Money.zero;
    var toReceive = Money.zero;
    var paymentCount = 0;
    for (final event in events) {
      final amount = event.amount;
      if (amount == null || !event.movesAccounts) continue;
      if (amount.isNegative) {
        toPay -= amount;
        paymentCount++;
      } else {
        toReceive += amount;
      }
    }
    return CashOutlook._(
      accountsBalance: accountsBalance,
      toPay: toPay,
      toReceive: toReceive,
      paymentCount: paymentCount,
    );
  }

  const CashOutlook._({
    required this.accountsBalance,
    required this.toPay,
    required this.toReceive,
    required this.paymentCount,
  });

  /// Saldo informado nas contas hoje.
  final Money accountsBalance;

  /// Total das saídas previstas, positivo.
  final Money toPay;

  /// Total das entradas previstas.
  final Money toReceive;

  /// Quantos compromissos de pagamento formam [toPay].
  final int paymentCount;

  /// Saldo das contas hoje mais o que entra menos o que sai.
  Money get projectedBalance => accountsBalance + toReceive - toPay;
}
