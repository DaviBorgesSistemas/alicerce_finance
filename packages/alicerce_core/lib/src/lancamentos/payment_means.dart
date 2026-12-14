/// Onde o lançamento acontece: numa conta ou num cartão (a coluna "Meio de
/// pagamento" do protótipo). O banco exige exatamente um dos dois.
///
/// Não confundir com `PaymentMethod`, a forma de pagamento (pix, boleto...).
sealed class PaymentMeans {
  const PaymentMeans();

  /// Id da conta ou do cartão.
  String get id;
}

final class AccountMeans extends PaymentMeans {
  const AccountMeans(this.accountId);

  final String accountId;

  @override
  String get id => accountId;

  @override
  bool operator ==(Object other) =>
      other is AccountMeans && other.accountId == accountId;

  @override
  int get hashCode => Object.hash(AccountMeans, accountId);
}

final class CardMeans extends PaymentMeans {
  const CardMeans(this.cardId);

  final String cardId;

  @override
  String get id => cardId;

  @override
  bool operator ==(Object other) =>
      other is CardMeans && other.cardId == cardId;

  @override
  int get hashCode => Object.hash(CardMeans, cardId);
}
