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
  const v3Snapshot = 'test/db/schema_snapshots/schema_v3.sql';
  const v4Snapshot = 'test/db/schema_snapshots/schema_v4.sql';
  const v5Snapshot = 'test/db/schema_snapshots/schema_v5.sql';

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

  group('da versão 2 em diante', () {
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
      expect(migrated.userVersion, currentSchemaVersion);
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

  group('da versão 3 para a 4', () {
    Database createVersion3Database() {
      final database = sqlite3.openInMemory()
        ..execute(File(v3Snapshot).readAsStringSync())
        ..execute(
          "INSERT INTO households (id, name, created_at, updated_at) "
          "VALUES ('h1', 'Ana e Davi', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');"
          "INSERT INTO category_groups (id, household_id, code, name, kind, color, created_at, updated_at) VALUES "
          "('g1', 'h1', 'obrig', 'Despesas obrigatórias', 'expense', '#1f6150', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z'),"
          "('g2', 'h1', 'naoobrig', 'Despesas não obrigatórias', 'expense', '#123456', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z'),"
          "('g3', 'h1', NULL, 'Pets', 'expense', '#1f6150', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');",
        );
      database.userVersion = 3;
      return database;
    }

    test('o banco fica igual ao criado do zero', () async {
      final migrated = createVersion3Database();
      final database = AppDatabase(NativeDatabase.opened(migrated));
      addTearDown(database.close);

      await database.customSelect('SELECT 1').get(); // dispara a migração

      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);
      expect(describeStructure(migrated), describeStructure(fromSchemaSql));
      expect(migrated.userVersion, currentSchemaVersion);
    });

    test('nasce a tabela de metas por subcategoria, vazia', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion3Database()),
      );
      addTearDown(database.close);

      expect(
        await database.select(database.subcategoryBudgetEntries).get(),
        isEmpty,
      );
    });

    test('a classificação padrão com a cor antiga ganha a cor nova', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion3Database()),
      );
      addTearDown(database.close);

      final mandatory = await (database.select(
        database.categoryGroups,
      )..where((group) => group.code.equals('obrig'))).getSingle();

      expect(mandatory.color, '#257de0');
    });

    test('cor que a família já tinha mudado fica como está', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion3Database()),
      );
      addTearDown(database.close);

      final optional = await (database.select(
        database.categoryGroups,
      )..where((group) => group.code.equals('naoobrig'))).getSingle();

      expect(optional.color, '#123456');
    });

    test('classificação criada pela família não muda de cor', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion3Database()),
      );
      addTearDown(database.close);

      final custom = await (database.select(
        database.categoryGroups,
      )..where((group) => group.code.isNull())).getSingle();

      expect(custom.color, '#1f6150');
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

      final executor = await openEncryptedDatabase(
        FileDatabaseLocation(dbFile),
        password,
      );
      await executor.close();

      final backup = backupFileBeforeMigration(dbFile, 1);
      expect(backup.path, endsWith('alicerce.db.bak-v1'));
      expect(backup.existsSync(), isTrue);
      expect(backup.lengthSync(), dbFile.lengthSync());
    });

    test('banco novo ou já atualizado não ganha cópia', () async {
      final created = AppDatabase(
        await openEncryptedDatabase(FileDatabaseLocation(dbFile), password),
      );
      await created.customSelect('SELECT 1').get();
      await created.close();

      final reopened = await openEncryptedDatabase(
        FileDatabaseLocation(dbFile),
        password,
      );
      await reopened.close();

      expect(tempDir.listSync().map((entry) => entry.uri.pathSegments.last), [
        'alicerce.db',
      ]);
    });
  });

  group('da versão 4 para a 5', () {
    Database createVersion4Database() {
      final database = sqlite3.openInMemory()
        ..execute(File(v4Snapshot).readAsStringSync())
        ..execute(
          "INSERT INTO households (id, name, monthly_invest_goal_cents, created_at, updated_at) "
          "VALUES ('h1', 'Ana e Davi', 150000, '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');",
        );
      database.userVersion = 4;
      return database;
    }

    test('o banco fica igual ao criado do zero', () async {
      final migrated = createVersion4Database();
      final database = AppDatabase(NativeDatabase.opened(migrated));
      addTearDown(database.close);

      await database.customSelect('SELECT 1').get(); // dispara a migração

      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);
      expect(describeStructure(migrated), describeStructure(fromSchemaSql));
      expect(migrated.userVersion, currentSchemaVersion);
    });

    test(
      'nasce a tabela da divisão da meta, vazia, e a meta continua',
      () async {
        final database = AppDatabase(
          NativeDatabase.opened(createVersion4Database()),
        );
        addTearDown(database.close);

        expect(
          await database.select(database.monthlyGoalShares).get(),
          isEmpty,
        );
        final household = await database
            .select(database.households)
            .getSingle();
        expect(household.monthlyInvestGoalCents, 150000);
      },
    );
  });

  group('da versão 5 para a 6', () {
    Database createVersion5Database() {
      final database = sqlite3.openInMemory()
        ..execute(File(v5Snapshot).readAsStringSync())
        ..execute(
          "INSERT INTO households (id, name, created_at, updated_at) "
          "VALUES ('h1', 'Ana e Davi', '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');"
          "INSERT INTO cards (id, household_id, name, last4, closing_day, due_day, created_at, updated_at) "
          "VALUES ('c1', 'h1', 'Nubank Platinum', '7772', 5, 12, '2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z');",
        );
      database.userVersion = 5;
      return database;
    }

    test('o banco fica igual ao criado do zero', () async {
      final migrated = createVersion5Database();
      final database = AppDatabase(NativeDatabase.opened(migrated));
      addTearDown(database.close);

      await database.customSelect('SELECT 1').get(); // dispara a migração

      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);
      expect(describeStructure(migrated), describeStructure(fromSchemaSql));
      expect(migrated.userVersion, currentSchemaVersion);
    });

    test('os cartões continuam lá, sem variante', () async {
      final database = AppDatabase(
        NativeDatabase.opened(createVersion5Database()),
      );
      addTearDown(database.close);

      final card = await database.select(database.cards).getSingle();

      expect(card.name, 'Nubank Platinum');
      expect(card.variant, isNull);
    });
  });
}
