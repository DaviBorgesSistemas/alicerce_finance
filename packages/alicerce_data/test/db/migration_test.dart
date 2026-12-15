import 'dart:io';

import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import 'describe_structure.dart';

/// Cada versão publicada do esquema fica guardada em `schema_snapshots/`
/// (o `schema.sql` daquela versão). O teste cria o banco antigo, abre com o
/// drift e confere se o resultado é igual ao banco criado do zero.
void main() {
  const v1Snapshot = 'test/db/schema_snapshots/schema_v1.sql';
  const v2Snapshot = 'test/db/schema_snapshots/schema_v2.sql';

  Database createVersion1Database() {
    final database = sqlite3.openInMemory()
      ..execute(File(v1Snapshot).readAsStringSync())
      ..execute(
        "INSERT INTO households (id, name, created_at, updated_at) "
        "VALUES ('h1', 'Ana e Davi', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');"
        "INSERT INTO accounts (id, household_id, institution, created_at, updated_at) "
        "VALUES ('a1', 'h1', 'Nubank', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');"
        "INSERT INTO transactions (id, household_id, date, amount_cents, merchant, account_id, created_at, updated_at) "
        "VALUES ('t1', 'h1', '2026-12-05', -45990, 'Mercado', 'a1', '2026-12-05T00:00:00.000Z', '2026-12-05T00:00:00.000Z');",
      );
    database.userVersion = 1;
    return database;
  }

  test(
    'da versão 1 para a atual, o banco fica igual ao criado do zero',
    () async {
      final migrated = createVersion1Database();
      final database = AppDatabase(NativeDatabase.opened(migrated));
      addTearDown(database.close);

      await database.customSelect('SELECT 1').get(); // dispara a migração

      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);
      expect(describeStructure(migrated), describeStructure(fromSchemaSql));
      expect(migrated.userVersion, currentSchemaVersion);
    },
  );

  group('da versão 2 para a 3', () {
    Database createVersion2Database() {
      final database = sqlite3.openInMemory()
        ..execute(File(v2Snapshot).readAsStringSync())
        ..execute(
          "INSERT INTO households (id, name, created_at, updated_at) "
          "VALUES ('h1', 'Ana e Davi', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');"
          "INSERT INTO debts (id, household_id, type, name, balance_cents, installment_cents, created_at, updated_at) "
          "VALUES ('d1', 'h1', 'financiamento', 'Carro', 3500000, 89000, '2026-12-05T00:00:00.000Z', '2026-12-05T00:00:00.000Z');",
        );
      database.userVersion = 2;
      return database;
    }

    test('o banco fica igual ao criado do zero', () async {
      final migrated = createVersion2Database();
      final database = AppDatabase(NativeDatabase.opened(migrated));
      addTearDown(database.close);

      await database.customSelect('SELECT 1').get(); // dispara a migração

      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);
      expect(describeStructure(migrated), describeStructure(fromSchemaSql));
      expect(migrated.userVersion, 3);
    });

    test('as dívidas continuam lá, sem dia de vencimento', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion2Database()),
      );
      addTearDown(database.close);

      final debt = await database.select(database.debts).getSingle();

      expect(debt.balanceCents, 3500000);
      expect(debt.dueDay, isNull);
    });

    test('nasce a tabela de fotografias do patrimônio, vazia', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion2Database()),
      );
      addTearDown(database.close);

      expect(await database.select(database.netWorthSnapshots).get(), isEmpty);
    });
  });

  test('os lançamentos da versão 1 continuam lá, sem forma de pagamento '
      'nem titular', () async {
    final database = AppDatabase(
      NativeDatabase.opened(createVersion1Database()),
    );
    addTearDown(database.close);

    final row = await (database.select(
      database.transactions,
    )..where((transaction) => transaction.id.equals('t1'))).getSingle();

    expect(row.amountCents, -45990);
    expect(row.paymentMethod, isNull);
    expect(row.personId, isNull);
  });

  group('cópia antes de migrar', () {
    late Directory tempDir;
    late File dbFile;
    const password = 'senha-de-teste-123';

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('alicerce_migration_');
      dbFile = File('${tempDir.path}/alicerce.db');
    });

    tearDown(() => tempDir.deleteSync(recursive: true));

    void createEncryptedVersion1File() {
      final database = sqlite3.open(dbFile.path);
      unlockDatabase(database, password);
      database
        ..execute(File(v1Snapshot).readAsStringSync())
        ..userVersion = 1
        ..close();
    }

    test('banco na versão 1 ganha a cópia alicerce.db.bak-v1', () async {
      createEncryptedVersion1File();

      final executor = await openEncryptedDatabase(dbFile, password);
      await executor.close();

      final backup = backupFileBeforeMigration(dbFile, 1);
      expect(backup.path, endsWith('alicerce.db.bak-v1'));
      expect(backup.existsSync(), isTrue);
      expect(backup.lengthSync(), dbFile.lengthSync());
    });

    test('banco novo ou já atualizado não ganha cópia', () async {
      final created = AppDatabase(
        await openEncryptedDatabase(dbFile, password),
      );
      await created.customSelect('SELECT 1').get();
      await created.close();

      final reopened = await openEncryptedDatabase(dbFile, password);
      await reopened.close();

      expect(tempDir.listSync().map((entry) => entry.uri.pathSegments.last), [
        'alicerce.db',
      ]);
    });
  });
}
