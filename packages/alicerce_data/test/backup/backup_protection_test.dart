import 'dart:convert';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:test/test.dart';

void main() {
  // Custo mínimo só para os testes não demorarem; o padrão é testado abaixo.
  const protection = BackupProtection(
    cost: Argon2Cost(memoryKibibytes: 64, iterations: 1, parallelism: 1),
  );
  const backupJson = '{"app":"alicerce","formatVersion":1,"tables":{}}';
  const password = 'senha-do-backup';

  test('o backup protegido volta igual com a mesma senha', () async {
    final protectedText = await protection.protect(
      backupJson,
      password: password,
    );

    final restored = await protection.unprotect(
      protectedText,
      password: password,
    );

    expect(restored, backupJson);
  });

  test('o arquivo protegido não deixa o conteúdo legível', () async {
    final protectedText = await protection.protect(
      backupJson,
      password: password,
    );

    expect(BackupProtection.isProtected(protectedText), isTrue);
    expect(protectedText, isNot(contains('formatVersion')));
  });

  test('um backup comum não é reconhecido como protegido', () {
    expect(BackupProtection.isProtected(backupJson), isFalse);
    expect(BackupProtection.isProtected('isto não é json'), isFalse);
  });

  test('senha errada é recusada com mensagem para a tela', () async {
    final protectedText = await protection.protect(
      backupJson,
      password: password,
    );

    expect(
      protection.unprotect(protectedText, password: 'outra-senha-qualquer'),
      throwsA(isA<WrongBackupPassword>()),
    );
  });

  test('duas proteções do mesmo backup geram arquivos diferentes', () async {
    final first = await protection.protect(backupJson, password: password);
    final second = await protection.protect(backupJson, password: password);

    expect(first, isNot(second), reason: 'sal e nonce são aleatórios');
  });

  test('conteúdo adulterado é recusado', () async {
    final protectedText = await protection.protect(
      backupJson,
      password: password,
    );
    final tampered = jsonDecode(protectedText) as Map<String, Object?>;
    final cipherBytes = base64Decode(tampered['cipherText']! as String);
    cipherBytes[0] ^= 0xFF;
    tampered['cipherText'] = base64Encode(cipherBytes);

    expect(
      protection.unprotect(jsonEncode(tampered), password: password),
      throwsA(isA<WrongBackupPassword>()),
    );
  });

  test('cabeçalho adulterado é recusado', () async {
    final protectedText = await protection.protect(
      backupJson,
      password: password,
    );
    final tampered = jsonDecode(protectedText) as Map<String, Object?>;
    tampered['iterations'] = 2;

    expect(
      protection.unprotect(jsonEncode(tampered), password: password),
      throwsA(isA<WrongBackupPassword>()),
    );
  });

  test(
    'custo de derivação absurdo no arquivo é recusado sem executar',
    () async {
      final protectedText = await protection.protect(
        backupJson,
        password: password,
      );
      final hostile = jsonDecode(protectedText) as Map<String, Object?>;
      hostile['memoryKib'] = 8 * 1024 * 1024;

      expect(
        protection.unprotect(jsonEncode(hostile), password: password),
        throwsA(isA<UnreadableBackup>()),
      );
    },
  );

  test('texto que não é backup protegido é ilegível', () {
    expect(
      protection.unprotect(backupJson, password: password),
      throwsA(isA<UnreadableBackup>()),
    );
  });

  test(
    'o custo padrão funciona de ponta a ponta',
    () async {
      const standard = BackupProtection();

      final protectedText = await standard.protect(
        backupJson,
        password: password,
      );

      expect(
        await standard.unprotect(protectedText, password: password),
        backupJson,
      );
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
