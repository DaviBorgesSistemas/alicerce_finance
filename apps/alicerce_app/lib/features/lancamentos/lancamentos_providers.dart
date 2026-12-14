import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../categorias/categories_provider.dart';
import '../contas/contas_providers.dart';
import 'lancamentos_controller.dart';
import 'payment_means_option.dart';
import 'transaction_listing.dart';

/// Lançamentos de um mês, atualizados a cada gravação.
final monthTransactionsProvider =
    StreamProvider.family<List<Transaction>, Month>(
      (ref, month) =>
          ref.watch(transactionRepositoryProvider).watchMonth(month),
    );

/// A listagem do mês exibido, com filtros, ordem, totais e seleção.
/// Carrega o mês anterior junto, para comparar os totais.
final transactionListingProvider = Provider<AsyncValue<TransactionListing>>((
  ref,
) {
  final view = ref.watch(lancamentosControllerProvider);
  final month = ref.watch(monthTransactionsProvider(view.month));
  final previous = ref.watch(monthTransactionsProvider(view.month.previous));
  final categories = ref.watch(categoriesProvider);

  for (final source in <AsyncValue<Object>>[month, previous, categories]) {
    if (source case AsyncError(:final error, :final stackTrace)) {
      return AsyncValue.error(error, stackTrace);
    }
  }
  final (monthValue, previousValue, categoriesValue) = (
    month.value,
    previous.value,
    categories.value,
  );
  if (monthValue == null || previousValue == null || categoriesValue == null) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data(
    TransactionListing.build(
      monthTransactions: monthValue,
      previousMonthTransactions: previousValue,
      categories: categoriesValue,
      filter: view.filter,
      sort: view.sort,
      selectedIds: view.selectedIds,
    ),
  );
});

/// Contas e cartões como opções de "Conta ou cartão" (formulário, filtro e
/// coluna da tabela).
final paymentMeansOptionsProvider =
    Provider<AsyncValue<List<PaymentMeansOption>>>((ref) {
      final accounts = ref.watch(accountsProvider);
      final cards = ref.watch(creditCardsProvider);
      for (final source in <AsyncValue<Object>>[accounts, cards]) {
        if (source case AsyncError(:final error, :final stackTrace)) {
          return AsyncValue.error(error, stackTrace);
        }
      }
      final (accountsValue, cardsValue) = (accounts.value, cards.value);
      if (accountsValue == null || cardsValue == null) {
        return const AsyncValue.loading();
      }
      return AsyncValue.data(paymentMeansOptionsOf(accountsValue, cardsValue));
    });
