import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';

/// Contas da família, atualizadas a cada gravação.
final accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// Cartões da família, atualizados a cada gravação.
final creditCardsProvider = StreamProvider<List<CreditCard>>(
  (ref) => ref.watch(creditCardRepositoryProvider).watchAll(),
);
