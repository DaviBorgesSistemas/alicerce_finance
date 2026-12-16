import 'package:alicerce_app/features/backup/automatic_backup.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_backup_files.dart';

final class _FakeBackupRepository implements BackupRepository {
  var exportCount = 0;

  @override
  Future<BackupDocument> export() async {
    exportCount++;
    return BackupDocument(
      schemaVersion: currentSchemaVersion,
      exportedAt: DateTime.utc(2026, 12, 16, 12),
      tables: {
        'households': [
          {'id': 'fam-1', 'name': 'Ana e Davi'},
        ],
      },
    );
  }

  @override
  Future<void> restore(BackupDocument backup) async {}

  @override
  Future<String> exportTransactionsCsv() async => '';
}

void main() {
  const protection = BackupProtection(
    cost: Argon2Cost(memoryKibibytes: 64, iterations: 1, parallelism: 1),
  );
  const folder = r'D:\OneDrive\Alicerce';
  final now = DateTime(2026, 12, 16, 9);

  late _FakeBackupRepository backups;
  late FakeBackupFiles files;
  late FakeBackupSettingsRepository settings;

  AutomaticBackup buildAutomaticBackup({String? password = 'senha-do-app'}) =>
      AutomaticBackup(
        backups: backups,
        settings: settings,
        protection: protection,
        files: files,
        password: password,
        now: () => now,
      );

  setUp(() {
    backups = _FakeBackupRepository();
    files = FakeBackupFiles();
    settings = FakeBackupSettingsRepository(
      const BackupSettings(automaticCopyFolder: folder),
    );
  });

  test('com a cópia desligada não grava nada', () async {
    settings = FakeBackupSettingsRepository();

    final result = await buildAutomaticBackup().runIfDue();

    expect(result, isA<AutomaticBackupNotDue>());
    expect(files.savedInFolders, isEmpty);
  });

  test(
    'grava na pasta uma cópia protegida pela senha do app e anota a data',
    () async {
      final result = await buildAutomaticBackup().runIfDue();

      expect(result, isA<AutomaticBackupSaved>());
      final copies = files.savedInFolders[folder]!;
      expect(copies.keys, ['alicerce-backup-2026-12-16-protegido.json']);
      expect(BackupProtection.isProtected(copies.values.single), isTrue);
      expect(
        await protection.unprotect(
          copies.values.single,
          password: 'senha-do-app',
        ),
        contains('"households"'),
      );
      final recorded = await settings.read();
      expect(recorded.lastAutomaticCopyAt, now);
      expect(recorded.lastBackupAt, now);
    },
  );

  test('dentro dos 7 dias da última cópia, não grava de novo', () async {
    await settings.recordBackup(DateTime(2026, 12, 12), isAutomaticCopy: true);

    final result = await buildAutomaticBackup().runIfDue();

    expect(result, isA<AutomaticBackupNotDue>());
    expect(backups.exportCount, 0);
    expect(files.savedInFolders, isEmpty);
  });

  test('pasta que sumiu vira aviso e não anota o backup', () async {
    files.missingFolders.add(folder);

    final result = await buildAutomaticBackup().runIfDue();

    expect(result, isA<AutomaticBackupFailed>());
    expect(
      (result as AutomaticBackupFailed).message,
      contains('Confira se a pasta ainda existe'),
    );
    expect((await settings.read()).lastBackupAt, isNull);
  });

  test(
    'sem a senha do app na memória, avisa em vez de gravar sem proteção',
    () async {
      final result = await buildAutomaticBackup(password: null).runIfDue();

      expect(result, isA<AutomaticBackupFailed>());
      expect(files.savedInFolders, isEmpty);
    },
  );
}
