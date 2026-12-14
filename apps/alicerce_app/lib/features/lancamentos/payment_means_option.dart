import 'package:alicerce_core/alicerce_core.dart';

/// Uma conta ou um cartão como o app mostra: nome, cor e, no cartão, os
/// dias da fatura.
final class PaymentMeansOption {
  const PaymentMeansOption({
    required this.means,
    required this.label,
    required this.colorHex,
    this.initials = '',
    this.billingDays,
  });

  final PaymentMeans means;

  /// "Nubank" ou "Nubank Platinum final 7772".
  final String label;
  final String colorHex;

  /// Sigla do selo da conta; vazia no cartão.
  final String initials;

  /// Só nos cartões.
  final BillingDays? billingDays;

  bool get isCard => means is CardMeans;
}

/// Contas primeiro, depois cartões, na ordem do cadastro.
List<PaymentMeansOption> paymentMeansOptionsOf(
  List<Account> accounts,
  List<CreditCard> cards,
) => [
  for (final account in accounts)
    PaymentMeansOption(
      means: AccountMeans(account.id),
      label: account.displayName,
      colorHex: account.colorHex,
      initials: account.initials,
    ),
  for (final card in cards)
    PaymentMeansOption(
      means: CardMeans(card.id),
      label: '${card.name} final ${card.lastFourDigits}',
      colorHex: card.colorHex,
      billingDays: card.billingDays,
    ),
];

/// A opção de [means]; `null` se a conta ou o cartão foram excluídos.
PaymentMeansOption? findPaymentMeansOption(
  List<PaymentMeansOption> options,
  PaymentMeans means,
) {
  for (final option in options) {
    if (option.means == means) return option;
  }
  return null;
}
