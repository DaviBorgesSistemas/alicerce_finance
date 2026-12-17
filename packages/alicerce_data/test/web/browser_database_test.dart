// Roda no navegador: `dart test -p chrome test/web`. O `sqlite3mc.wasm` desta
// pasta é o mesmo de apps/alicerce_app/web (versão do pacote sqlite3).
@TestOn('browser')
library;

import 'package:alicerce_data/alicerce_data.dart';
import 'package:alicerce_data/src/db/platform/web/database_platform.dart'
    show BrowserDatabaseLocation;
import 'package:drift/drift.dart' hide isNull;
import 'package:test/test.dart';

void main() {
  const location = BrowserDatabaseLocation('teste-banco-do-navegador');

  tearDown(location.delete);

  test('guarda os dados, reabre com a senha certa e recusa a errada', () async {
    expect(await location.exists(), isFalse);

    final created = _RawDatabase(
      await openEncryptedDatabase(location, 'senha da família'),
    );
    await created.customStatement('CREATE TABLE notes (text TEXT NOT NULL);');
    await created.customInsert("INSERT INTO notes VALUES ('farmácia');");
    await created.close();
    expect(await location.exists(), isTrue);

    await expectLater(
      openEncryptedDatabase(location, 'outra senha'),
      throwsA(isA<WrongPassword>()),
    );

    final reopened = _RawDatabase(
      await openEncryptedDatabase(location, 'senha da família'),
    );
    final rows = await reopened.customSelect('SELECT text FROM notes').get();
    await reopened.close();
    expect(rows.single.read<String>('text'), 'farmácia');
  });

  test('cria o esquema completo do Alicerce', () async {
    final database = AppDatabase(
      await openEncryptedDatabase(location, 'senha da família'),
    );
    addTearDown(database.close);

    expect(await findHousehold(database), isNull);
  });
}

final class _RawDatabase extends GeneratedDatabase {
  _RawDatabase(super.executor);

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  Iterable<DatabaseSchemaEntity> get allSchemaEntities => const [];

  @override
  int get schemaVersion => 1;
}
