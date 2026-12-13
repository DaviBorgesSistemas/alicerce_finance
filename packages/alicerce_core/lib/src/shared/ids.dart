import 'package:uuid/uuid.dart';

/// Gera os ids das linhas. Os ids nascem no próprio app, então dois
/// computadores nunca geram o mesmo (ADR 0006).
///
/// É uma interface para os testes poderem usar ids previsíveis.
abstract interface class IdGenerator {
  String newId();
}

/// UUID v7: aleatório e em ordem cronológica (os primeiros 48 bits são o
/// instante em milissegundos), o que mantém os índices do SQLite compactos.
final class UuidV7Generator implements IdGenerator {
  const UuidV7Generator();

  static const _uuid = Uuid();

  @override
  String newId() => _uuid.v7();
}
