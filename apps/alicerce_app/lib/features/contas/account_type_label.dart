import 'package:alicerce_core/alicerce_core.dart';

/// Nome do tipo de conta na interface.
extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.checking => 'Conta corrente',
    AccountType.savings => 'Poupança',
    AccountType.investment => 'Investimento',
    AccountType.wallet => 'Carteira',
    AccountType.other => 'Outra',
  };
}
