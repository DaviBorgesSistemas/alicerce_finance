import 'dart:io';

import 'package:alicerce_app/app/session/session.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fluxo completo da sessão com um banco criptografado de verdade, numa
/// pasta temporária.
void main() {
  late Directory tempDir;
  late ProviderContainer container;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('alicerce_session_');
    container = _containerFor(File('${tempDir.path}/Alicerce/alicerce.db'));
  });

  tearDown(() async {
    await container.read(sessionProvider.notifier).lock();
    container.dispose();
    tempDir.deleteSync(recursive: true);
  });

  SessionController controller() => container.read(sessionProvider.notifier);
  SessionState state() => container.read(sessionProvider);

  final family = FamilyDraft(
    householdName: 'Ana, Davi e Elisa',
    holders: ['Ana', 'Davi'],
    dependents: ['Elisa'],
  );

  test('primeira execução: senha, família e app aberto', () async {
    expect(state(), isA<NeedsPassword>());

    await controller().createPassword('senha da família');
    expect(state(), isA<NeedsFamily>());

    await controller().createFamily(family);
    final unlocked = state() as Unlocked;
    expect(unlocked.household.name, 'Ana, Davi e Elisa');
  });

  test('bloquear e abrir de novo com a senha', () async {
    await controller().createPassword('senha da família');
    await controller().createFamily(family);

    await controller().lock();
    expect(state(), isA<Locked>());

    await expectLater(
      controller().unlock('senha errada'),
      throwsA(isA<WrongPassword>()),
    );
    await controller().unlock('senha da família');
    expect(state(), isA<Unlocked>());
  });

  test('com o banco já criado, o app começa bloqueado', () async {
    await controller().createPassword('senha da família');
    await controller().lock();

    final reopened = _containerFor(
      File('${tempDir.path}/Alicerce/alicerce.db'),
    );
    addTearDown(reopened.dispose);

    expect(reopened.read(sessionProvider), isA<Locked>());
  });

  test('senha criada sem família: ao abrir, pede a família', () async {
    await controller().createPassword('senha da família');
    await controller().lock();

    await controller().unlock('senha da família');

    expect(state(), isA<NeedsFamily>());
  });

  test('depois de 5 erros, impõe espera antes de tentar de novo', () async {
    await controller().createPassword('senha da família');
    await controller().lock();

    for (var attempt = 0; attempt < 5; attempt++) {
      await expectLater(
        controller().unlock('errada'),
        throwsA(isA<WrongPassword>()),
      );
    }

    expect(controller().remainingWait, greaterThan(Duration.zero));
    await expectLater(
      controller().unlock('senha da família'),
      throwsStateError,
    );
  });

  test(
    'trocar a senha exige a atual e passa a valer na próxima abertura',
    () async {
      await controller().createPassword('senha antiga');
      await controller().createFamily(family);

      await expectLater(
        controller().changePassword(
          currentPassword: 'errada',
          newPassword: 'senha nova 2026',
        ),
        throwsA(isA<WrongPassword>()),
      );
      await controller().changePassword(
        currentPassword: 'senha antiga',
        newPassword: 'senha nova 2026',
      );
      await controller().lock();

      await expectLater(
        controller().unlock('senha antiga'),
        throwsA(isA<WrongPassword>()),
      );
      await controller().unlock('senha nova 2026');
      expect(state(), isA<Unlocked>());
    },
  );

  group('dados de exemplo', () {
    late BackupDocument exampleDocument;

    setUp(() {
      exampleDocument = PrototypeBackup.convert(
        File('assets/exemplo/familia-exemplo.json').readAsStringSync(),
        schemaVersion: currentSchemaVersion,
        now: DateTime.utc(2026, 12, 16),
      ).document;
    });

    Future<void> openFamilyApp() async {
      await controller().createPassword('senha da família');
      await controller().createFamily(family);
    }

    test('abre a família de exemplo sem tocar nos dados reais', () async {
      await openFamilyApp();

      await controller().startExample(exampleDocument);

      final example = state() as Unlocked;
      expect(example.isExample, isTrue);
      expect(example.household.name, 'Ana, Davi e Elisa');
      expect(
        File('${tempDir.path}/Alicerce/alicerce-exemplo.db').existsSync(),
        isTrue,
      );
    });

    test('voltar traz a família real de volta e descarta o exemplo', () async {
      await openFamilyApp();
      final realHouseholdId = (state() as Unlocked).household.id;
      await controller().startExample(exampleDocument);

      await controller().leaveExample();

      final back = state() as Unlocked;
      expect(back.isExample, isFalse);
      expect(back.household.id, realHouseholdId);
      expect(
        File('${tempDir.path}/Alicerce/alicerce-exemplo.db').existsSync(),
        isFalse,
      );
    });

    test('bloquear com o exemplo aberto descarta o exemplo', () async {
      await openFamilyApp();
      await controller().startExample(exampleDocument);

      await controller().lock();

      expect(state(), isA<Locked>());
      expect(
        File('${tempDir.path}/Alicerce/alicerce-exemplo.db').existsSync(),
        isFalse,
      );
      await controller().unlock('senha da família');
      expect((state() as Unlocked).isExample, isFalse);
    });

    test('não abre o exemplo duas vezes seguidas', () async {
      await openFamilyApp();
      await controller().startExample(exampleDocument);

      await expectLater(
        controller().startExample(exampleDocument),
        throwsStateError,
      );
    });
  });

  test('senha curta é recusada antes de criar o banco', () async {
    await expectLater(
      controller().createPassword('curta'),
      throwsArgumentError,
    );

    expect(state(), isA<NeedsPassword>());
  });
}

ProviderContainer _containerFor(File databaseFile) => ProviderContainer(
  overrides: [
    databaseLocationProvider.overrideWithValue(
      FileDatabaseLocation(databaseFile),
    ),
    databaseExistedAtStartupProvider.overrideWithValue(
      databaseFile.existsSync(),
    ),
  ],
);
