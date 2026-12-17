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
  const Unlocked(this.connection, this.household, {this.isExample = false});

  final OpenConnection connection;
  final Household household;

  /// Verdadeiro enquanto o app mostra os dados de exemplo, num banco à parte:
  /// nada do que se faz aí chega aos dados da família.
  final bool isExample;
}

/// O banco aberto e o que é preciso para gravar nele.
final class OpenConnection {
  const OpenConnection({required this.database, required this.writer});

  final AppDatabase database;
  final SyncedWriter writer;
}

/// Onde fica o banco da família. Os testes trocam por uma pasta temporária.
final databaseLocationProvider = Provider<DatabaseLocation>(
  (ref) => defaultDatabaseLocation(),
);

/// Se o banco já existia quando o app abriu: decide entre pedir a senha e
/// cadastrar a família. Descobrir isso é assíncrono na web, então o `main`
/// responde antes de montar o app.
final databaseExistedAtStartupProvider = Provider<bool>(
  (ref) => throw UnimplementedError(
    'O main (ou o teste) precisa informar se o banco já existe.',
  ),
);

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

  DatabaseLocation get _location => ref.read(databaseLocationProvider);

  /// A sessão com os dados reais, guardada enquanto os dados de exemplo
  /// estão na tela.
  Unlocked? _sessionBeforeExample;

  /// A senha do app, se o banco está aberto agora.
  String? get openPassword => _openPassword;

  @override
  SessionState build() => ref.read(databaseExistedAtStartupProvider)
      ? const Locked()
      : const NeedsPassword();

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
      location: _location,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    _openPassword = newPassword;
  }

  /// Mostra os dados de exemplo ([document]) num banco à parte, criado de
  /// novo a cada vez e protegido pela senha do app. Os dados da família não
  /// são tocados nem fechados: [leaveExample] volta a eles na hora.
  Future<void> startExample(BackupDocument document) async {
    final current = state;
    final password = _openPassword;
    if (current is! Unlocked || current.isExample || password == null) {
      throw StateError('Os dados de exemplo só abrem com o app desbloqueado.');
    }
    await _deleteExampleFile();
    final connection = await _open(
      password,
      location: _exampleLocation,
      keepsPassword: false,
    );
    try {
      final householdId = await data.createFamily(
        database: connection.database,
        writer: connection.writer,
        ids: _ids,
        draft: FamilyDraft(
          householdName: 'Exemplo',
          holders: const ['Exemplo'],
        ),
      );
      await DriftBackupRepository(
        database: connection.database,
        writer: connection.writer,
        householdId: householdId,
      ).restore(document);
      final household = await findHousehold(connection.database);
      _sessionBeforeExample = current;
      state = Unlocked(connection, household!, isExample: true);
    } on Object {
      await connection.database.close();
      await _deleteExampleFile();
      rethrow;
    }
  }

  /// Sai dos dados de exemplo, descarta o banco deles e volta para os dados
  /// da família.
  Future<void> leaveExample() async {
    final current = state;
    final realSession = _sessionBeforeExample;
    if (current is! Unlocked || !current.isExample || realSession == null) {
      throw StateError('Os dados de exemplo não estão abertos.');
    }
    _sessionBeforeExample = null;
    state = realSession;
    await current.connection.database.close();
    await _deleteExampleFile();
  }

  /// Fecha o banco e volta para a tela de senha. Se os dados de exemplo
  /// estão abertos, fecha também o banco da família e descarta o de exemplo.
  Future<void> lock() async {
    final connections = [
      for (final session in [state, _sessionBeforeExample])
        switch (session) {
          NeedsFamily(:final connection) ||
          Unlocked(:final connection) => connection,
          _ => null,
        },
    ].nonNulls.toList();
    if (connections.isEmpty) return;
    final hadExample = _sessionBeforeExample != null;
    _openPassword = null;
    _sessionBeforeExample = null;
    state = const Locked();
    for (final connection in connections) {
      await connection.database.close();
    }
    if (hadExample) await _deleteExampleFile();
  }

  DatabaseLocation get _exampleLocation =>
      _location.sibling('alicerce-exemplo.db');

  Future<void> _deleteExampleFile() => _exampleLocation.delete();

  /// Abre o banco em [location] (o da família, se omitido). [keepsPassword]
  /// guarda a senha na memória; o banco de exemplo não mexe nela.
  Future<OpenConnection> _open(
    String password, {
    DatabaseLocation? location,
    bool keepsPassword = true,
  }) async {
    final database = AppDatabase(
      await openEncryptedDatabase(location ?? _location, password),
    );
    final writer = await SyncedWriter.open(database);
    if (keepsPassword) _openPassword = password;
    return OpenConnection(database: database, writer: writer);
  }
}
