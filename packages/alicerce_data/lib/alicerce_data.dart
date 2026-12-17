/// Acesso a dados do Alicerce: banco SQLite criptografado (drift + SQLCipher),
/// repositórios, importação, backup e sincronização.
library;

export 'src/db/app_database.dart'
    show AppDatabase, Household, currentSchemaVersion;
export 'src/db/database_location.dart'
    show
        DatabaseLocation,
        FileDatabaseLocation,
        backupFileBeforeMigration,
        defaultDatabaseFile;
export 'src/db/encrypted_database.dart'
    show
        EncryptionUnavailable,
        OpenDatabaseFailure,
        WrongPassword,
        changePassword,
        unlockDatabase;
// O que muda conforme a plataforma: SQLCipher em arquivo (Windows, Android e
// iOS) ou SQLite3 Multiple Ciphers em WebAssembly no IndexedDB (web, ADR 0017).
export 'src/db/platform/native/database_platform.dart'
    if (dart.library.js_interop) 'src/db/platform/web/database_platform.dart'
    show
        changeDatabasePassword,
        databaseLocationIn,
        defaultDatabaseLocation,
        openEncryptedDatabase;
export 'src/familia/family_setup.dart' show createFamily, findHousehold;
export 'src/importacao/spreadsheet_goals_reader.dart' show readSpreadsheetGoals;
export 'src/importacao/file_statement_reader.dart'
    show FileStatementReader, maxStatementBytes, statementFileSha256;
export 'src/repositories/drift_account_repository.dart'
    show DriftAccountRepository;
export 'src/backup/backup_protection.dart' show Argon2Cost, BackupProtection;
export 'src/repositories/drift_backup_repository.dart'
    show DriftBackupRepository;
export 'src/repositories/drift_backup_settings_repository.dart'
    show DriftBackupSettingsRepository;
export 'src/repositories/drift_first_use_tips_repository.dart'
    show DriftFirstUseTipsRepository;
export 'src/repositories/drift_notification_settings_repository.dart'
    show DriftNotificationSettingsRepository;
export 'src/repositories/drift_budget_repository.dart'
    show DriftBudgetRepository;
export 'src/repositories/drift_card_statement_repository.dart'
    show DriftCardStatementRepository;
export 'src/repositories/drift_categorization_rule_repository.dart'
    show DriftCategorizationRuleRepository;
export 'src/repositories/drift_category_catalog_repository.dart'
    show DriftCategoryCatalogRepository;
export 'src/repositories/drift_category_repository.dart'
    show DriftCategoryRepository;
export 'src/repositories/drift_credit_card_repository.dart'
    show DriftCreditCardRepository;
export 'src/repositories/drift_household_repository.dart'
    show DriftHouseholdRepository;
export 'src/repositories/drift_insurance_policy_repository.dart'
    show DriftInsurancePolicyRepository;
export 'src/repositories/drift_investment_repository.dart'
    show DriftInvestmentRepository;
export 'src/repositories/drift_debt_repository.dart' show DriftDebtRepository;
export 'src/repositories/drift_monthly_goal_split_repository.dart'
    show DriftMonthlyGoalSplitRepository;
export 'src/repositories/drift_net_worth_snapshot_repository.dart'
    show DriftNetWorthSnapshotRepository;
export 'src/repositories/drift_possession_repository.dart'
    show DriftPossessionRepository;
export 'src/repositories/drift_project_repository.dart'
    show DriftProjectRepository;
export 'src/repositories/drift_retirement_repository.dart'
    show DriftRetirementRepository;
export 'src/repositories/drift_person_repository.dart'
    show DriftPersonRepository;
export 'src/repositories/drift_protection_need_repository.dart'
    show DriftProtectionNeedRepository;
export 'src/repositories/drift_report_repository.dart'
    show DriftReportRepository;
export 'src/repositories/drift_statement_import_repository.dart'
    show DriftStatementImportRepository;
export 'src/repositories/drift_subcategory_budget_repository.dart'
    show DriftSubcategoryBudgetRepository;
export 'src/repositories/drift_transaction_repository.dart'
    show DriftTransactionRepository;
export 'src/seed/default_categories.dart' show seedDefaultCategories;
export 'src/sync/synced_writer.dart' show SyncedWriter;
