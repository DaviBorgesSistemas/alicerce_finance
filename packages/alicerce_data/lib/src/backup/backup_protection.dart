import 'dart:convert';
import 'dart:isolate';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:cryptography/cryptography.dart';

/// Custo do Argon2id, gravado no cabeçalho do arquivo para que um backup
/// antigo continue abrindo se os valores padrão mudarem um dia.
final class Argon2Cost {
  const Argon2Cost({
    required this.memoryKibibytes,
    required this.iterations,
    required this.parallelism,
  });

  /// Mínimo recomendado pela OWASP para Argon2id: 19 MiB e 2 passadas.
  static const standard = Argon2Cost(
    memoryKibibytes: 19456,
    iterations: 2,
    parallelism: 1,
  );

  static const _maxMemoryKibibytes = 256 * 1024;
  static const _maxIterations = 10;
  static const _maxParallelism = 8;

  final int memoryKibibytes;
  final int iterations;
  final int parallelism;

  /// Valores que um arquivo vindo de fora pode pedir sem virar abuso de
  /// memória ou de tempo.
  bool get isWithinLimits =>
      memoryKibibytes >= 8 * parallelism &&
      memoryKibibytes <= _maxMemoryKibibytes &&
      iterations >= 1 &&
      iterations <= _maxIterations &&
      parallelism >= 1 &&
      parallelism <= _maxParallelism;
}

/// Proteção do arquivo de backup por senha (Segurança 5.2): Argon2id deriva a
/// chave e AES-256-GCM cifra e autentica o JSON do backup.
///
/// O arquivo protegido é um JSON com o cabeçalho em claro (algoritmo, custo,
/// sal e nonce) e o conteúdo cifrado. O cabeçalho entra na autenticação do
/// GCM, então alterá-lo faz o arquivo ser recusado.
final class BackupProtection {
  const BackupProtection({this.cost = Argon2Cost.standard});

  final Argon2Cost cost;

  static const _appName = 'alicerce';
  static const _formatVersion = 1;
  static const _saltBytes = 16;

  /// O texto é um backup protegido por senha (e não um backup comum)?
  static bool isProtected(String text) {
    final decoded = _tryDecodeObject(text);
    return decoded != null && decoded['protectedBackup'] != null;
  }

  /// Cifra [backupJson] com [password]. O resultado é o texto do arquivo.
  ///
  /// A derivação da chave é pesada de propósito, então roda em outro
  /// isolate para não travar a janela (na web não há isolate e ela roda na
  /// própria tela, por alguns segundos).
  Future<String> protect(String backupJson, {required String password}) {
    final cost = this.cost;
    return _runOffTheMainThread(() => _protect(backupJson, password, cost));
  }

  /// Abre um backup protegido. Lança [WrongBackupPassword] se a senha não
  /// confere ou o arquivo foi alterado, e [UnreadableBackup] se o texto não
  /// for um backup protegido do Alicerce.
  Future<String> unprotect(String protectedText, {required String password}) {
    return _runOffTheMainThread(() => _unprotect(protectedText, password));
  }

  static Future<String> _protect(
    String backupJson,
    String password,
    Argon2Cost cost,
  ) async {
    final cipher = AesGcm.with256bits();
    final salt = _randomBytes(_saltBytes);
    final nonce = cipher.newNonce();
    final header = _Header(cost: cost, salt: salt, nonce: nonce);
    final key = await _deriveKey(password, header);
    final box = await cipher.encrypt(
      utf8.encode(backupJson),
      secretKey: key,
      nonce: nonce,
      aad: header.authenticatedBytes,
    );
    return const JsonEncoder.withIndent('  ').convert({
      ...header.toJson(),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  static Future<String> _unprotect(
    String protectedText,
    String password,
  ) async {
    final json = _tryDecodeObject(protectedText);
    if (json == null || json['protectedBackup'] != _formatVersion) {
      throw const UnreadableBackup();
    }
    final _Header header;
    final List<int> cipherText;
    final List<int> mac;
    try {
      header = _Header.fromJson(json);
      cipherText = base64Decode(json['cipherText']! as String);
      mac = base64Decode(json['mac']! as String);
    } on Object {
      throw const UnreadableBackup();
    }
    final key = await _deriveKey(password, header);
    try {
      final clearText = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: header.nonce, mac: Mac(mac)),
        secretKey: key,
        aad: header.authenticatedBytes,
      );
      return utf8.decode(clearText);
    } on SecretBoxAuthenticationError {
      throw const WrongBackupPassword();
    }
  }

  static Future<SecretKey> _deriveKey(String password, _Header header) {
    final argon2 = Argon2id(
      memory: header.cost.memoryKibibytes,
      iterations: header.cost.iterations,
      parallelism: header.cost.parallelism,
      hashLength: 32,
    );
    return argon2.deriveKeyFromPassword(password: password, nonce: header.salt);
  }

  static Map<String, Object?>? _tryDecodeObject(String text) {
    try {
      final decoded = jsonDecode(text);
      return decoded is Map<String, Object?> && decoded['app'] == _appName
          ? decoded
          : null;
    } on FormatException {
      return null;
    }
  }

  static List<int> _randomBytes(int length) =>
      SecretKeyData.random(length: length).bytes;
}

/// O cabeçalho em claro do arquivo protegido.
final class _Header {
  const _Header({required this.cost, required this.salt, required this.nonce});

  factory _Header.fromJson(Map<String, Object?> json) {
    if (json['kdf'] != _kdfName) throw const FormatException('kdf');
    final cost = Argon2Cost(
      memoryKibibytes: json['memoryKib']! as int,
      iterations: json['iterations']! as int,
      parallelism: json['parallelism']! as int,
    );
    // O arquivo não é confiável: um custo absurdo travaria o computador.
    if (!cost.isWithinLimits) throw const FormatException('custo');
    return _Header(
      cost: cost,
      salt: base64Decode(json['salt']! as String),
      nonce: base64Decode(json['nonce']! as String),
    );
  }

  static const _kdfName = 'argon2id';

  final Argon2Cost cost;
  final List<int> salt;
  final List<int> nonce;

  /// Tudo o que o GCM autentica junto com o conteúdo.
  List<int> get authenticatedBytes => utf8.encode(
    '$_kdfName|${cost.memoryKibibytes}|${cost.iterations}|${cost.parallelism}'
    '|${base64Encode(salt)}|${base64Encode(nonce)}',
  );

  Map<String, Object?> toJson() => {
    'app': BackupProtection._appName,
    'protectedBackup': BackupProtection._formatVersion,
    'kdf': _kdfName,
    'memoryKib': cost.memoryKibibytes,
    'iterations': cost.iterations,
    'parallelism': cost.parallelism,
    'salt': base64Encode(salt),
    'nonce': base64Encode(nonce),
  };
}

/// Verdadeiro quando o app foi compilado para o navegador.
const _isBrowser = bool.fromEnvironment('dart.library.js_interop');

/// Isolates não existem no navegador: lá, [work] roda na thread da tela.
Future<T> _runOffTheMainThread<T>(Future<T> Function() work) =>
    _isBrowser ? work() : Isolate.run(work);
