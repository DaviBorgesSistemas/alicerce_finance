import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

/// Repositórios da família aberta. As telas leem e gravam só por eles
/// (nunca nas tabelas); os testes de tela trocam por versões em memória.
///
/// Só existem com o app aberto: as telas do menu nem aparecem antes disso.

final personRepositoryProvider = Provider<PersonRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftPersonRepository(
    database: session.connection.database,
    householdId: session.household.id,
  );
});

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftAccountRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final creditCardRepositoryProvider = Provider<CreditCardRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftCreditCardRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftCategoryRepository(
    database: session.connection.database,
    householdId: session.household.id,
  );
});

final categorizationRuleRepositoryProvider =
    Provider<CategorizationRuleRepository>((ref) {
      final session = _unlockedSession(ref);
      return DriftCategorizationRuleRepository(
        database: session.connection.database,
        writer: session.connection.writer,
        householdId: session.household.id,
      );
    });

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftTransactionRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

/// Relógio das telas ("hoje"), trocado nos testes por um dia fixo.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

Unlocked _unlockedSession(Ref ref) {
  final session = ref.watch(sessionProvider);
  if (session is Unlocked) return session;
  throw StateError('O app está bloqueado.');
}
