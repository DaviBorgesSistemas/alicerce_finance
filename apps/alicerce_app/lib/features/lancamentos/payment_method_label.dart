import 'package:alicerce_core/alicerce_core.dart';

extension PaymentMethodLabel on PaymentMethod {
  /// Nome da forma de pagamento na tela.
  String get label => switch (this) {
    PaymentMethod.pix => 'Pix',
    PaymentMethod.debit => 'Débito',
    PaymentMethod.credit => 'Crédito',
    PaymentMethod.boleto => 'Boleto',
    PaymentMethod.cash => 'Dinheiro',
    PaymentMethod.transfer => 'Transferência',
    PaymentMethod.other => 'Outra',
  };
}
