import 'dart:io';

import 'package:alicerce_data/src/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import '../../tool/reference_files.dart';
import 'describe_structure.dart';

void main() {
  test('as cópias geradas estão iguais às de docs/banco '
      '(se falhar: dart run tool/reference_files.dart)', () {
    for (final file in referenceFiles()) {
      expect(
        File(file.targetPath).readAsStringSync().replaceAll('\r\n', '\n'),
        file.expectedContent(),
        reason: file.targetPath,
      );
    }
  });

  test(
    'o banco criado pelo drift tem a mesma estrutura do schema.sql',
    () async {
      final fromSchemaSql = sqlite3.openInMemory()
        ..execute(File('../../docs/banco/schema.sql').readAsStringSync());
      addTearDown(fromSchemaSql.close);

      final fromDrift = sqlite3.openInMemory();
      final database = AppDatabase(NativeDatabase.opened(fromDrift));
      addTearDown(database.close);
      await database.customSelect('SELECT 1').get(); // dispara o onCreate

      final expected = describeStructure(fromSchemaSql);
      expect(expected, hasLength(28));
      expect(describeStructure(fromDrift), expected);
    },
  );

  test('as regras do banco valem nas tabelas do drift', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database.customStatement(
      "INSERT INTO households (id, name, created_at, updated_at) "
      "VALUES ('h1', 'Família', '2026-12-13T00:00:00.000Z', '2026-12-13T00:00:00.000Z')",
    );

    // Lançamento sem conta nem cartão é proibido (exatamente um meio).
    expect(
      database.customStatement(
        "INSERT INTO transactions (id, household_id, date, description, amount_cents, created_at, updated_at) "
        "VALUES ('t1', 'h1', '2026-12-13', 'Mercado', -4599, 'x', 'x')",
      ),
      throwsA(isA<SqliteException>()),
    );
  });
}
