import 'person.dart';
import 'person_draft.dart';

/// Pessoas da família.
abstract interface class PersonRepository {
  /// Titulares e dependentes, na ordem do cadastro. Emite de novo a cada
  /// mudança.
  Stream<List<Person>> watchAll();

  /// Cadastra uma pessoa no fim da lista e devolve o id dela. Lança
  /// [ArgumentError] se o [draft] tiver problemas
  /// ([PersonDraft.problems]).
  Future<String> create(PersonDraft draft);

  /// Troca o nome e a data de nascimento da pessoa [id]; o tipo (titular ou
  /// dependente) não muda. Lança [ArgumentError] se o [draft] tiver problemas
  /// e [StateError] se a pessoa não existir.
  Future<void> update(String id, PersonDraft draft);

  /// Remove a pessoa (exclusão lógica; veja [restore]). Lança
  /// [PersonRemovalBlocked] se ela for o único titular ou se algum registro
  /// ainda apontar para ela, e [StateError] se não existir.
  Future<void> delete(String id);

  /// Desfaz [delete].
  Future<void> restore(String id);

  /// Informa (ou apaga, com `null`) a data de nascimento da pessoa. Lança
  /// [ArgumentError] se a data for inválida (veja [Person.birthDateProblem])
  /// e [StateError] se a pessoa não existir.
  Future<void> setBirthDate(String personId, DateTime? birthDate);
}
