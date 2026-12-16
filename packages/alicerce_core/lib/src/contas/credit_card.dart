import '../shared/money.dart';
import 'credit_card_draft.dart';
import 'credit_card_variant.dart';
import 'statement_cycle.dart';

/// Cartão de crédito. As compras entram na fatura pelo dia de fechamento
/// ([billingDays]); a fatura é paga pela [paymentAccountId].
final class CreditCard {
  const CreditCard({
    required this.id,
    required this.name,
    required this.lastFourDigits,
    required this.limit,
    required this.billingDays,
    required this.colorHex,
    this.ownerPersonId,
    this.paymentAccountId,
    this.variant,
  });

  final String id;

  /// "Nubank Platinum".
  final String name;

  /// Final do número do cartão: "1234".
  final String lastFourDigits;
  final Money limit;
  final BillingDays billingDays;

  /// Cor do chip, `#rrggbb`.
  final String colorHex;

  /// Titular; `null` = não definido.
  final String? ownerPersonId;

  /// Conta que paga a fatura; `null` = ainda não definida.
  final String? paymentAccountId;

  /// Platinum, Gold…; `null` = sem variante.
  final CreditCardVariant? variant;

  /// Os dados editáveis, para abrir o formulário de edição.
  CreditCardDraft toDraft() => CreditCardDraft(
    name: name,
    lastFourDigits: lastFourDigits,
    limit: limit,
    closingDay: billingDays.closingDay,
    dueDay: billingDays.dueDay,
    colorHex: colorHex,
    ownerPersonId: ownerPersonId,
    paymentAccountId: paymentAccountId,
    variant: variant,
  );
}
