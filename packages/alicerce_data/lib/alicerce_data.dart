/// Acesso a dados do Alicerce: banco SQLite criptografado (drift + SQLCipher),
/// repositórios, importação, backup e sincronização.
library;

export 'src/db/app_database.dart' show AppDatabase, Household, Person;
export 'src/db/database_location.dart' show defaultDatabaseFile;
export 'src/db/encrypted_database.dart'
    show
        EncryptionUnavailable,
        OpenDatabaseFailure,
        WrongPassword,
        changeDatabasePassword,
        changePassword,
        openEncryptedDatabase,
        unlockDatabase;
export 'src/familia/family_setup.dart' show createFamily, findHousehold;
export 'src/seed/default_categories.dart' show seedDefaultCategories;
export 'src/sync/synced_writer.dart' show SyncedWriter;
