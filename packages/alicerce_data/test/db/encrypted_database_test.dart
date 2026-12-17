import 'dart:convert';
import 'dart:io';

import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('alicerce_db_test_');
    dbFile = File('${tempDir.path}/alicerce.db');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  /// Cria o banco com uma tabela e uma linha, e fecha.
  void createDatabaseWithOneRow(String password) {
    final database = sqlite3.open(dbFile.path);
    unlockDatabase(database, password);
    database
      ..execute('CREATE TABLE notes (text TEXT NOT NULL) STRICT;')
      ..execute("INSERT INTO notes VALUES ('mercado de dezembro');")
      ..close();
  }

  List<String> readNotes(String password) {
    final database = sqlite3.open(dbFile.path);
    try {
      unlockDatabase(database, password);
      return [
        for (final row in database.select('SELECT text FROM notes;'))
          row['text'] as String,
      ];
    } finally {
      database.close();
    }
  }

  test(
    'o SQLite carregado é o SQLCipher, com SQLite 3.37+ (tabelas STRICT)',
    () {
      final database = sqlite3.open(':memory:');
      addTearDown(database.close);

      final cipherVersion = database.select('PRAGMA cipher_version;');
      expect(cipherVersion, isNotEmpty);
      printOnFailure('SQLCipher ${cipherVersion.first.values.first}');

      final (major, minor) = (
        sqlite3.version.versionNumber ~/ 1000000,
        sqlite3.version.versionNumber ~/ 1000 % 1000,
      );
      expect(
        major > 3 || (major == 3 && minor >= 37),
        isTrue,
        reason: 'SQLite ${sqlite3.version.libVersion}',
      );
    },
  );

  test('cria o banco e reabre com a mesma senha', () {
    createDatabaseWithOneRow('senha da família');

    expect(readNotes('senha da família'), ['mercado de dezembro']);
  });

  test('senha errada é recusada com WrongPassword', () {
    createDatabaseWithOneRow('senha da família');

    expect(() => readNotes('outra senha'), throwsA(isA<WrongPassword>()));
  });

  test('o arquivo não é legível sem a senha', () {
    createDatabaseWithOneRow('senha da família');

    final bytes = dbFile.readAsBytesSync();
    final asText = latin1.decode(bytes);
    expect(asText.startsWith('SQLite format 3'), isFalse);
    expect(asText.contains('mercado de dezembro'), isFalse);
  });

  test('trocar a senha: a nova abre e a antiga deixa de abrir', () {
    createDatabaseWithOneRow('senha antiga');

    final database = sqlite3.open(dbFile.path);
    unlockDatabase(database, 'senha antiga');
    changePassword(database, 'senha nova');
    database.close();

    expect(readNotes('senha nova'), ['mercado de dezembro']);
    expect(() => readNotes('senha antiga'), throwsA(isA<WrongPassword>()));
  });

  test("senha com aspas e acentos funciona (O'Brien, ç, ã)", () {
    const password = "O'Brien ação ç \"x\"";
    createDatabaseWithOneRow(password);

    expect(readNotes(password), ['mercado de dezembro']);
  });

  test('senha vazia é recusada (gravaria o arquivo sem criptografia)', () {
    final database = sqlite3.open(dbFile.path);
    addTearDown(database.close);

    expect(() => unlockDatabase(database, ''), throwsArgumentError);
  });

  test(
    'o esquema de referência (docs/banco/schema.sql) carrega no banco criptografado',
    () {
      final schema = File('../../docs/banco/schema.sql').readAsStringSync();
      final database = sqlite3.open(dbFile.path);
      addTearDown(database.close);
      unlockDatabase(database, 'senha da família');

      database.execute(schema);

      final tables = database.select(
        "SELECT count(*) AS total FROM sqlite_master WHERE type = 'table';",
      );
      expect(tables.first['total'], 29);
    },
  );

  group('pelo drift', () {
    test('abre, grava e lê com a senha certa', () async {
      final executor = await openEncryptedDatabase(
        FileDatabaseLocation(dbFile),
        'senha da família',
      );
      final database = _RawDatabase(executor);
      addTearDown(database.close);

      await database.customStatement(
        'CREATE TABLE notes (text TEXT NOT NULL) STRICT;',
      );
      await database.customInsert("INSERT INTO notes VALUES ('farmácia');");
      final rows = await database.customSelect('SELECT text FROM notes;').get();

      expect(rows.single.read<String>('text'), 'farmácia');
    });

    test('senha errada é recusada antes da primeira consulta', () async {
      createDatabaseWithOneRow('senha da família');

      expect(
        openEncryptedDatabase(FileDatabaseLocation(dbFile), 'outra senha'),
        throwsA(isA<WrongPassword>()),
      );
    });

    test('troca a senha pelo drift, conferindo a atual', () async {
      final executor = await openEncryptedDatabase(
        FileDatabaseLocation(dbFile),
        'senha antiga',
      );
      final database = _RawDatabase(executor);
      await database.customStatement(
        'CREATE TABLE notes (text TEXT NOT NULL) STRICT;',
      );
      await database.customInsert("INSERT INTO notes VALUES ('luz');");

      await expectLater(
        changeDatabasePassword(
          database,
          location: FileDatabaseLocation(dbFile),
          currentPassword: 'errada',
          newPassword: 'senha nova',
        ),
        throwsA(isA<WrongPassword>()),
      );
      await changeDatabasePassword(
        database,
        location: FileDatabaseLocation(dbFile),
        currentPassword: 'senha antiga',
        newPassword: 'senha nova',
      );
      await database.close();

      expect(readNotesFromFile(dbFile, 'senha nova'), ['luz']);
      expect(
        () => readNotesFromFile(dbFile, 'senha antiga'),
        throwsA(isA<WrongPassword>()),
      );
    });

    test('cria a pasta do banco se ela não existir', () async {
      final nested = File('${tempDir.path}/Alicerce/alicerce.db');
      final database = _RawDatabase(
        await openEncryptedDatabase(
          FileDatabaseLocation(nested),
          'senha da família',
        ),
      );
      await database.customSelect('SELECT 1').get();
      await database.close();

      expect(nested.existsSync(), isTrue);
    });

    test('as chaves estrangeiras ficam ligadas', () async {
      final executor = await openEncryptedDatabase(
        FileDatabaseLocation(dbFile),
        'senha da família',
      );
      final database = _RawDatabase(executor);
      addTearDown(database.close);

      final rows = await database.customSelect('PRAGMA foreign_keys;').get();

      expect(rows.single.data.values.single, 1);
    });
  });
}

List<String> readNotesFromFile(File file, String password) {
  final database = sqlite3.open(file.path);
  try {
    unlockDatabase(database, password);
    return [
      for (final row in database.select('SELECT text FROM notes;'))
        row['text'] as String,
    ];
  } finally {
    database.close();
  }
}

/// Banco drift sem tabelas geradas, só para os testes de conexão.
class _RawDatabase extends GeneratedDatabase {
  _RawDatabase(super.executor);

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  int get schemaVersion => 1;
}
