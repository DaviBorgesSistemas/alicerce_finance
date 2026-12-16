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
    writer: session.connection.writer,
    householdId: session.household.id,
    now: ref.watch(clockProvider),
  );
});

final retirementRepositoryProvider = Provider<RetirementRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftRetirementRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final householdRepositoryProvider = Provider<HouseholdRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftHouseholdRepository(
    database: session.connection.database,
    writer: session.connection.writer,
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

final cardStatementRepositoryProvider = Provider<CardStatementRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftCardStatementRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftBackupRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final backupSettingsRepositoryProvider = Provider<BackupSettingsRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftBackupSettingsRepository(
    database: session.connection.database,
    now: ref.watch(clockProvider),
  );
});

final notificationSettingsRepositoryProvider =
    Provider<NotificationSettingsRepository>((ref) {
      final session = _unlockedSession(ref);
      return DriftNotificationSettingsRepository(
        database: session.connection.database,
        now: ref.watch(clockProvider),
      );
    });

final firstUseTipsRepositoryProvider = Provider<FirstUseTipsRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftFirstUseTipsRepository(
    database: session.connection.database,
    now: ref.watch(clockProvider),
  );
});

/// A proteção por senha do arquivo de backup; os testes trocam por uma de
/// custo mínimo para não esperar a derivação de chave.
final backupProtectionProvider = Provider<BackupProtection>(
  (_) => const BackupProtection(),
);

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftCategoryRepository(
    database: session.connection.database,
    householdId: session.household.id,
  );
});

final categoryCatalogRepositoryProvider = Provider<CategoryCatalogRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftCategoryCatalogRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
    now: ref.watch(clockProvider),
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

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftBudgetRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final subcategoryBudgetRepositoryProvider =
    Provider<SubcategoryBudgetRepository>((ref) {
      final session = _unlockedSession(ref);
      return DriftSubcategoryBudgetRepository(
        database: session.connection.database,
        writer: session.connection.writer,
        householdId: session.household.id,
        categoryBudgets: ref.watch(budgetRepositoryProvider),
      );
    });

final investmentRepositoryProvider = Provider<InvestmentRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftInvestmentRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final monthlyGoalSplitRepositoryProvider = Provider<MonthlyGoalSplitRepository>(
  (ref) {
    final session = _unlockedSession(ref);
    return DriftMonthlyGoalSplitRepository(
      database: session.connection.database,
      writer: session.connection.writer,
      householdId: session.household.id,
    );
  },
);

final possessionRepositoryProvider = Provider<PossessionRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftPossessionRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftProjectRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final insurancePolicyRepositoryProvider = Provider<InsurancePolicyRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftInsurancePolicyRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final protectionNeedRepositoryProvider = Provider<ProtectionNeedRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftProtectionNeedRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftDebtRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

final netWorthSnapshotRepositoryProvider = Provider<NetWorthSnapshotRepository>(
  (ref) {
    final session = _unlockedSession(ref);
    return DriftNetWorthSnapshotRepository(
      database: session.connection.database,
      writer: session.connection.writer,
      householdId: session.household.id,
    );
  },
);

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final session = _unlockedSession(ref);
  return DriftReportRepository(
    database: session.connection.database,
    householdId: session.household.id,
  );
});

final statementImportRepositoryProvider = Provider<StatementImportRepository>((
  ref,
) {
  final session = _unlockedSession(ref);
  return DriftStatementImportRepository(
    database: session.connection.database,
    writer: session.connection.writer,
    householdId: session.household.id,
  );
});

/// Leitor dos arquivos de extrato (CSV e OFX); os testes de tela podem
/// trocar por um leitor de mentira.
final statementReaderProvider = Provider<StatementReader>(
  (_) => const FileStatementReader(),
);

/// Relógio das telas ("hoje"), trocado nos testes por um dia fixo.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

Unlocked _unlockedSession(Ref ref) {
  final session = ref.watch(sessionProvider);
  if (session is Unlocked) return session;
  throw StateError('O app está bloqueado.');
}
