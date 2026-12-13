import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('família completa não tem problemas', () {
    final draft = FamilyDraft(
      householdName: 'Ana, Davi e Elisa',
      holders: ['Ana', 'Davi'],
      dependents: ['Elisa'],
    );

    expect(draft.problems(), isEmpty);
  });

  test('ignora espaços e campos em branco', () {
    final draft = FamilyDraft(
      householdName: '  Família Borges ',
      holders: [' Davi ', '', '   '],
    );

    expect(draft.householdName, 'Família Borges');
    expect(draft.holders, ['Davi']);
  });

  test('exige nome da família e pelo menos um titular', () {
    final draft = FamilyDraft(householdName: ' ', holders: ['']);

    expect(draft.problems(), [
      'Dê um nome para a família.',
      'Cadastre pelo menos um titular.',
    ]);
  });

  test('nomes repetidos (sem diferenciar maiúsculas) são recusados', () {
    final draft = FamilyDraft(
      householdName: 'Família',
      holders: ['Ana'],
      dependents: ['ana'],
    );

    expect(draft.problems(), hasLength(1));
  });
}
