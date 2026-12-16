import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 16, 12);
  late AppDatabase database;
  late DriftNotificationSettingsRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftNotificationSettingsRepository(
      database: database,
      now: () => now,
    );
  });

  tearDown(() => database.close());

  test(
    'sem nada gravado, o aviso do Windows vem ligado e sem histórico',
    () async {
      final settings = await repository.read();

      expect(settings.isSystemEnabled, isTrue);
      expect(settings.notifiedKeys, isEmpty);
    },
  );

  test('desliga e religa o aviso do Windows', () async {
    await repository.saveSystemEnabled(isEnabled: false);
    expect((await repository.read()).isSystemEnabled, isFalse);

    await repository.saveSystemEnabled(isEnabled: true);
    expect((await repository.read()).isSystemEnabled, isTrue);
  });

  test('lembra de quais alertas já avisou e quando', () async {
    await repository.markNotified(['goal:2026-12:c-mercado'], now);

    final settings = await repository.read();
    expect(settings.wasNotified('goal:2026-12:c-mercado'), isTrue);
    expect(settings.notifiedKeys['goal:2026-12:c-mercado'], now);
    expect(settings.wasNotified('goal:2026-12:c-lazer'), isFalse);
  });

  test('marcar de novo mantém os avisos anteriores', () async {
    await repository.markNotified(['a'], now);
    await repository.markNotified(['b'], now);

    final settings = await repository.read();
    expect(settings.notifiedKeys.keys, unorderedEquals(['a', 'b']));
  });

  test('esquece marcas mais velhas que o prazo de retenção', () async {
    final old = now.subtract(notifiedKeyRetention + const Duration(days: 1));
    await repository.markNotified(['velho'], old);

    await repository.markNotified(['novo'], now);

    final settings = await repository.read();
    expect(settings.notifiedKeys.keys, ['novo']);
  });

  test('desligar o aviso não apaga o histórico', () async {
    await repository.markNotified(['a'], now);

    await repository.saveSystemEnabled(isEnabled: false);

    expect((await repository.read()).wasNotified('a'), isTrue);
  });

  test('watch entrega a mudança', () async {
    final changes = repository.watch().map((s) => s.isSystemEnabled);
    final expectation = expectLater(changes, emitsInOrder([true, false]));

    await Future<void>.delayed(Duration.zero);
    await repository.saveSystemEnabled(isEnabled: false);

    await expectation;
  });
}
