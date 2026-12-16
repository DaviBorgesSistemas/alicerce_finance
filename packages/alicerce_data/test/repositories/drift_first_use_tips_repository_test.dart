import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late DriftFirstUseTipsRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftFirstUseTipsRepository(database: database);
  });

  tearDown(() => database.close());

  test('sem nada gravado, nenhuma dica foi dispensada', () async {
    expect(await repository.watchDismissedTipIds().first, isEmpty);
  });

  test('dispensar duas dicas mantém as duas, sem repetir', () async {
    await repository.dismiss('lancamentos');
    await repository.dismiss('plano');
    await repository.dismiss('plano');

    expect(await repository.watchDismissedTipIds().first, {
      'lancamentos',
      'plano',
    });
  });

  test('mostrar tudo de novo esquece as dispensas', () async {
    await repository.dismiss('lancamentos');

    await repository.showAllAgain();

    expect(await repository.watchDismissedTipIds().first, isEmpty);
  });
}
