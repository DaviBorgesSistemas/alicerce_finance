import 'dart:io';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart' hide createFamily;
import 'package:alicerce_data/alicerce_data.dart' as data show createFamily;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Em que ponto o app está: define qual tela aparece.
sealed class SessionState {
  const SessionState();
}

/// Primeira execução: ainda não há banco; falta criar a senha.
final class NeedsPassword extends SessionState {
  const NeedsPassword();
}

/// Há banco, mas ele está fechado: falta digitar a senha.
final class Locked extends SessionState {
  const Locked();
}

/// Banco aberto, mas a família ainda não foi cadastrada.
final class NeedsFamily extends SessionState {
  const NeedsFamily(this.connection);

  final OpenConnection connection;
}

/// Tudo pronto: o app mostra as telas.
final class Unlocked extends SessionState {
  const Unlocked(this.connection, this.household);

  final OpenConnection connection;
  final Household household;
}

/// O banco aberto e o que é preciso para gravar nele.
final class OpenConnection {
  const OpenConnection({required this.database, required this.writer});

  final AppDatabase database;
  final SyncedWriter writer;
}

/// Onde fica o arquivo do banco. Os testes trocam por uma pasta temporária.
final databaseFileProvider = Provider<File>((ref) => defaultDatabaseFile());

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// Abre, fecha e cria o banco, e cadastra a família.
class SessionController extends Notifier<SessionState> {
  final _throttle = UnlockThrottle();
  static const _ids = UuidV7Generator();

  /// A senha com que o banco está aberto, só na memória e só enquanto o app
  /// está desbloqueado. Serve à cópia automática do backup, que protege o
  /// arquivo com a mesma senha do app (nunca é gravada em disco).
  String? _openPassword;

  File get _file => ref.read(databaseFileProvider);

  /// A senha do app, se o banco está aberto agora.
  String? get openPassword => _openPassword;

  @override
  SessionState build() =>
      _file.existsSync() ? const Locked() : const NeedsPassword();

  /// Quanto falta para poder tentar a senha de novo.
  Duration get remainingWait => _throttle.remainingWait;

  /// Primeira execução: cria o banco criptografado com [password].
  Future<void> createPassword(String password) async {
    final problem = PasswordPolicy.problemWith(password);
    if (problem != null) throw ArgumentError(problem);
    state = NeedsFamily(await _open(password));
  }

  /// Abre o banco. Lança [WrongPassword] se a senha não conferir e
  /// [StateError] se ainda estiver na espera depois de muitos erros.
  Future<void> unlock(String password) async {
    if (remainingWait > Duration.zero) {
      throw StateError('Aguarde para tentar de novo.');
    }
    final OpenConnection connection;
    try {
      connection = await _open(password);
    } on WrongPassword {
      _throttle.recordFailure();
      rethrow;
    }
    _throttle.recordSuccess();

    final household = await findHousehold(connection.database);
    state = household == null
        ? NeedsFamily(connection)
        : Unlocked(connection, household);
  }

  /// Cadastra a família na primeira execução e entra no app.
  Future<void> createFamily(FamilyDraft draft) async {
    final current = state;
    if (current is! NeedsFamily) throw StateError('Família já cadastrada.');
    final connection = current.connection;
    await data.createFamily(
      database: connection.database,
      writer: connection.writer,
      ids: _ids,
      draft: draft,
    );
    final household = await findHousehold(connection.database);
    state = Unlocked(connection, household!);
  }

  /// Lê a família de novo no banco e refaz as telas com ela. Chame depois de
  /// trocar os dados de uma vez (restauração de backup): a família do backup
  /// pode ser outra.
  Future<void> reloadHousehold() async {
    final current = state;
    if (current is! Unlocked) throw StateError('O app está bloqueado.');
    final connection = current.connection;
    final household = await findHousehold(connection.database);
    state = household == null
        ? NeedsFamily(connection)
        : Unlocked(connection, household);
  }

  /// Troca a senha. Lança [WrongPassword] se [currentPassword] não conferir.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final problem = PasswordPolicy.problemWith(newPassword);
    if (problem != null) throw ArgumentError(problem);
    final current = state;
    if (current is! Unlocked) throw StateError('O app está bloqueado.');
    await changeDatabasePassword(
      current.connection.database,
      file: _file,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    _openPassword = newPassword;
  }

  /// Fecha o banco e volta para a tela de senha.
  Future<void> lock() async {
    final connection = switch (state) {
      NeedsFamily(:final connection) ||
      Unlocked(:final connection) => connection,
      _ => null,
    };
    if (connection == null) return;
    _openPassword = null;
    state = const Locked();
    await connection.database.close();
  }

  Future<OpenConnection> _open(String password) async {
    final database = AppDatabase(await openEncryptedDatabase(_file, password));
    final writer = await SyncedWriter.open(database);
    _openPassword = password;
    return OpenConnection(database: database, writer: writer);
  }
}
