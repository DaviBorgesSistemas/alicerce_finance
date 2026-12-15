import 'person.dart';

/// Pessoas da família.
abstract interface class PersonRepository {
  /// Titulares e dependentes, na ordem do cadastro. Emite de novo a cada
  /// mudança.
  Stream<List<Person>> watchAll();

  /// Informa (ou apaga, com `null`) a data de nascimento da pessoa. Lança
  /// [ArgumentError] se a data for inválida (veja [Person.birthDateProblem])
  /// e [StateError] se a pessoa não existir.
  Future<void> setBirthDate(String personId, DateTime? birthDate);
}
