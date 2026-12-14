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

/// Totais de todas as faturas, atualizados a cada gravação.
final statementTotalsProvider = StreamProvider<List<StatementTotals>>(
  (ref) => ref.watch(cardStatementRepositoryProvider).watchTotals(),
);

/// Qual fatura de qual cartão.
typedef StatementKey = ({String cardId, Month month});

/// Compras e pagamentos de uma fatura.
final statementTransactionsProvider =
    StreamProvider.family<List<Transaction>, StatementKey>(
      (ref, key) => ref
          .watch(cardStatementRepositoryProvider)
          .watchStatement(key.cardId, key.month),
    );
