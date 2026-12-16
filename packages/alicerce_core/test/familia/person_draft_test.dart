import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final today = DateTime(2026, 12, 16);
  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);

  test('ignora espaços sobrando no nome e as horas da data de nascimento', () {
    final draft = PersonDraft(
      name: '  Elisa ',
      kind: PersonKind.dependent,
      birthDate: DateTime(2020, 3, 9, 14, 30),
    );

    expect(draft.name, 'Elisa');
    expect(draft.birthDate, DateTime(2020, 3, 9));
  });

  test('nome e data válidos não têm problemas', () {
    final draft = PersonDraft(
      name: 'Davi',
      kind: PersonKind.holder,
      birthDate: DateTime(1988, 12, 15),
    );

    expect(draft.problems(others: [ana], today: today), isEmpty);
  });

  test('a data de nascimento é opcional', () {
    final draft = PersonDraft(name: 'Davi', kind: PersonKind.holder);

    expect(draft.problems(others: [ana], today: today), isEmpty);
  });

  test('nome em branco é recusado', () {
    final draft = PersonDraft(name: '  ', kind: PersonKind.holder);

    expect(draft.problems(others: const [], today: today), {
      PersonField.name: 'Informe o nome.',
    });
  });

  test('nome repetido é recusado sem diferenciar maiúsculas', () {
    final draft = PersonDraft(name: 'ANA', kind: PersonKind.dependent);

    expect(
      draft.problems(others: [ana], today: today)[PersonField.name],
      'Já existe alguém com esse nome; use um apelido.',
    );
  });

  test('data de nascimento no futuro é recusada', () {
    final draft = PersonDraft(
      name: 'Davi',
      kind: PersonKind.holder,
      birthDate: DateTime(2027, 1, 1),
    );

    expect(
      draft.problems(others: const [], today: today)[PersonField.birthDate],
      'A data de nascimento não pode estar no futuro.',
    );
  });

  test('a edição parte dos valores da pessoa', () {
    final draft = PersonDraft.from(
      Person(
        id: 'p-davi',
        name: 'Davi',
        kind: PersonKind.holder,
        birthDate: DateTime(1988, 12, 15),
      ),
    );

    expect(draft.name, 'Davi');
    expect(draft.kind, PersonKind.holder);
    expect(draft.birthDate, DateTime(1988, 12, 15));
  });
}
