import 'package:alicerce_core/alicerce_core.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// O que o lançamento aponta e precisa existir na família: a conta, o
/// cartão (com os dias da fatura) e a categoria de transferência.
final class TransactionReferences {
  TransactionReferences({
    required AppDatabase database,
    required String householdId,
  }) : _database = database,
       _householdId = householdId;

  final AppDatabase _database;
  final String _householdId;

  /// Dias de fechamento e vencimento do cartão; `null` para conta. Lança
  /// [StateError] se a conta ou o cartão não forem da família.
  Future<BillingDays?> billingDaysOf(PaymentMeans means) async {
    switch (means) {
      case AccountMeans(:final accountId):
        await checkAccountExists(accountId);
        return null;
      case CardMeans(:final cardId):
        final cards = _database.cards;
        final card =
            await (_database.select(cards)..where(
                  (card) =>
                      card.id.equals(cardId) &
                      card.householdId.equals(_householdId) &
                      card.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (card == null) throw StateError('cards: linha $cardId não existe');
        return BillingDays(closingDay: card.closingDay, dueDay: card.dueDay);
    }
  }

  Future<void> checkAccountExists(String accountId) async {
    final accounts = _database.accounts;
    final account =
        await (_database.select(accounts)..where(
              (account) =>
                  account.id.equals(accountId) &
                  account.householdId.equals(_householdId) &
                  account.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (account == null) {
      throw StateError('accounts: linha $accountId não existe');
    }
  }

  /// A categoria neutra "Transferência entre contas" da família; `null` se
  /// ela foi excluída (a transferência fica fora dos totais assim mesmo).
  Future<String?> transferCategoryId() =>
      _categoryIdOf(DefaultCategoryCodes.transfer);

  /// A categoria neutra "Pagamento fatura de cartão" da família; `null` se
  /// ela foi excluída.
  Future<String?> statementPaymentCategoryId() =>
      _categoryIdOf(DefaultCategoryCodes.statementPayment);

  /// A categoria "Aplicação em investimentos" da família; `null` se ela foi
  /// excluída (o lançamento fica sem categoria).
  Future<String?> investmentContributionCategoryId() =>
      _categoryIdOf(DefaultCategoryCodes.investmentContribution);

  /// A categoria "Resgate de investimentos" da família; `null` se ela foi
  /// excluída.
  Future<String?> investmentWithdrawalCategoryId() =>
      _categoryIdOf(DefaultCategoryCodes.investmentWithdrawal);

  Future<String?> _categoryIdOf(String code) async {
    final categories = _database.categories;
    final category =
        await (_database.select(categories)
              ..where(
                (category) =>
                    category.householdId.equals(_householdId) &
                    category.code.equals(code) &
                    category.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return category?.id;
  }
}
