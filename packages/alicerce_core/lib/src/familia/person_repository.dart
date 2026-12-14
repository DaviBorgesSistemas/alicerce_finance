import 'person.dart';

/// Leitura das pessoas da família.
abstract interface class PersonRepository {
  /// Titulares e dependentes, na ordem do cadastro. Emite de novo a cada
  /// mudança.
  Stream<List<Person>> watchAll();
}
