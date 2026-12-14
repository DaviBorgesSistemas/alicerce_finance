import 'dart:convert';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const currentSchemaVersion = 2;

  BackupDocument sample() => BackupDocument(
    schemaVersion: 2,
    exportedAt: DateTime.utc(2026, 12, 14, 18),
    tables: {
      'households': [
        {'id': 'fam-1', 'name': 'Ana e Davi', 'deleted_at': null},
      ],
      'accounts': [
        {
          'id': 'conta-1',
          'household_id': 'fam-1',
          'institution': 'Nubank',
          'balance_cents': 331839,
          'deleted_at': null,
        },
      ],
      'transactions': [
        {
          'id': 't-1',
          'household_id': 'fam-1',
          'amount_cents': -45990,
          'deleted_at': null,
        },
        {
          'id': 't-2',
          'household_id': 'fam-1',
          'amount_cents': -1000,
          'deleted_at': '2026-12-01T10:00:00.000Z',
        },
      ],
    },
  );

  BackupDocument parse(String json) =>
      BackupDocument.parse(json, currentSchemaVersion: currentSchemaVersion);

  /// O backup de exemplo com um campo trocado, já como texto.
  String json({void Function(Map<String, Object?> file)? change}) {
    final file = jsonDecode(sample().toJson()) as Map<String, Object?>;
    change?.call(file);
    return jsonEncode(file);
  }

  test('o que foi gravado volta igual ao ler', () {
    final read = parse(sample().toJson());

    expect(read.schemaVersion, 2);
    expect(read.exportedAt, DateTime.utc(2026, 12, 14, 18));
    expect(read.tables['accounts']!.single['balance_cents'], 331839);
    expect(read.tables['transactions'], hasLength(2));
  });

  test('o resumo conta só o que não foi excluído', () {
    final preview = parse(sample().toJson()).preview;

    expect(preview.householdName, 'Ana e Davi');
    expect(preview.transactionCount, 1);
    expect(preview.accountCount, 1);
    expect(preview.cardCount, 0);
  });

  test('texto que não é JSON é ilegível', () {
    expect(() => parse('{ cortado'), throwsA(isA<UnreadableBackup>()));
  });

  test('JSON de outro programa é ilegível', () {
    final other = json(change: (file) => file['app'] = 'outro');

    expect(() => parse(other), throwsA(isA<UnreadableBackup>()));
  });

  test('linha com valor que não cabe no banco é ilegível', () {
    final broken = json(
      change: (file) {
        final tables = file['tables']! as Map<String, Object?>;
        (tables['accounts']! as List<Object?>).add({
          'id': 'conta-2',
          'household_id': 'fam-1',
          'extra': [1, 2],
        });
      },
    );

    expect(() => parse(broken), throwsA(isA<UnreadableBackup>()));
  });

  test('formato mais novo que o do app pede atualização', () {
    final newer = json(change: (file) => file['formatVersion'] = 99);

    expect(() => parse(newer), throwsA(isA<BackupFromNewerVersion>()));
  });

  test('esquema mais novo que o do app pede atualização', () {
    final newer = json(change: (file) => file['schemaVersion'] = 3);

    expect(() => parse(newer), throwsA(isA<BackupFromNewerVersion>()));
  });

  test('esquema mais antigo ainda é aceito', () {
    final older = json(change: (file) => file['schemaVersion'] = 1);

    expect(parse(older).schemaVersion, 1);
  });

  test('linha de outra família deixa o backup inconsistente', () {
    final mixed = json(
      change: (file) {
        final tables = file['tables']! as Map<String, Object?>;
        (tables['accounts']! as List<Object?>).add({
          'id': 'conta-2',
          'household_id': 'fam-outra',
        });
      },
    );

    expect(() => parse(mixed), throwsA(isA<InconsistentBackup>()));
  });

  test('backup sem família é inconsistente', () {
    final empty = json(
      change: (file) {
        (file['tables']! as Map<String, Object?>)['households'] = [];
      },
    );

    expect(() => parse(empty), throwsA(isA<InconsistentBackup>()));
  });
}
