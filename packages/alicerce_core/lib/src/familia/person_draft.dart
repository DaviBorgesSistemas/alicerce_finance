import '../shared/stored_date.dart';
import 'person.dart';

/// O que a família preenche ao cadastrar ou editar uma pessoa, já limpo
/// (sem espaços sobrando). O [kind] só vale no cadastro: titular não vira
/// dependente (e vice-versa), porque contas, apólices e renda apontam para
/// titulares.
final class PersonDraft {
  PersonDraft({required String name, required this.kind, DateTime? birthDate})
    : name = name.trim(),
      birthDate = birthDate == null ? null : dateOnly(birthDate);

  /// Os valores atuais de [person], para abrir o formulário de edição.
  PersonDraft.from(Person person)
    : this(name: person.name, kind: person.kind, birthDate: person.birthDate);

  final String name;
  final PersonKind kind;

  /// `null` = não informada (só o simulador de aposentadoria exige).
  final DateTime? birthDate;

  /// Problemas que impedem salvar, por campo, prontos para a tela. [others]
  /// são as outras pessoas da família (sem a que está sendo editada), para
  /// recusar nome repetido, sem diferenciar maiúsculas.
  /// Vazio = pode salvar.
  Map<PersonField, String> problems({
    required Iterable<Person> others,
    required DateTime today,
  }) {
    final date = birthDate;
    final dateProblem = date == null
        ? null
        : Person.birthDateProblem(date, today);
    final isNameTaken = others.any(
      (person) => person.name.toLowerCase() == name.toLowerCase(),
    );
    return {
      if (name.isEmpty)
        PersonField.name: 'Informe o nome.'
      else if (isNameTaken)
        PersonField.name: 'Já existe alguém com esse nome; use um apelido.',
      PersonField.birthDate: ?dateProblem,
    };
  }
}

enum PersonField { name, birthDate }
