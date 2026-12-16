import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftBackupSettingsRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftBackupSettingsRepository(
      database: database,
      now: () => DateTime.utc(2026, 12, 16, 12),
    );
  });

  tearDown(() => database.close());

  test('sem nada gravado, tudo vem desligado e sem histórico', () async {
    final settings = await repository.read();

    expect(settings.isAutomaticCopyEnabled, isFalse);
    expect(settings.lastBackupAt, isNull);
    expect(settings.lastAutomaticCopyAt, isNull);
  });

  test('guarda a pasta da cópia automática e permite desligar', () async {
    await repository.saveAutomaticCopyFolder(r'D:\OneDrive\Alicerce');
    expect(
      (await repository.read()).automaticCopyFolder,
      r'D:\OneDrive\Alicerce',
    );

    await repository.saveAutomaticCopyFolder(null);
    expect((await repository.read()).isAutomaticCopyEnabled, isFalse);
  });

  test('backup manual anota só o último backup', () async {
    final at = DateTime.utc(2026, 12, 15, 18);

    await repository.recordBackup(at, isAutomaticCopy: false);

    final settings = await repository.read();
    expect(settings.lastBackupAt, at);
    expect(settings.lastAutomaticCopyAt, isNull);
  });

  test('cópia automática anota o último backup e a última cópia', () async {
    final at = DateTime.utc(2026, 12, 16, 9);
    await repository.saveAutomaticCopyFolder(r'D:\OneDrive\Alicerce');

    await repository.recordBackup(at, isAutomaticCopy: true);

    final settings = await repository.read();
    expect(settings.lastBackupAt, at);
    expect(settings.lastAutomaticCopyAt, at);
    expect(settings.automaticCopyFolder, r'D:\OneDrive\Alicerce');
  });

  test('quem observa recebe cada mudança', () async {
    final folders = <String?>[];
    final subscription = repository.watch().listen(
      (settings) => folders.add(settings.automaticCopyFolder),
    );
    await pumpEventQueue();

    await repository.saveAutomaticCopyFolder(r'D:\Nuvem');
    await pumpEventQueue();
    await subscription.cancel();

    expect(folders, [null, r'D:\Nuvem']);
  });

  test('as preferências ficam fora da fila de sincronização', () async {
    await repository.saveAutomaticCopyFolder(r'D:\Nuvem');

    expect(await database.select(database.syncOutbox).get(), isEmpty);
  });
}
