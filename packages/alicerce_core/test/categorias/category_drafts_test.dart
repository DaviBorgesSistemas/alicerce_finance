import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  group('CategoryGroupDraft', () {
    test('tira os espaços do nome e aceita uma classificação completa', () {
      final draft = CategoryGroupDraft(
        name: '  Pets  ',
        kind: CategoryGroupKind.expense,
        colorHex: '#257de0',
      );

      expect(draft.name, 'Pets');
      expect(draft.problems(), isEmpty);
    });

    test('pede o nome quando só há espaços', () {
      final draft = CategoryGroupDraft(
        name: '   ',
        kind: CategoryGroupKind.expense,
        colorHex: '#257de0',
      );

      expect(draft.problems(), {
        CategoryGroupField.name: 'Dê um nome à classificação.',
      });
    });

    test('recusa nome maior que o limite', () {
      final draft = CategoryGroupDraft(
        name: 'a' * (CategoryGroupDraft.maxNameLength + 1),
        kind: CategoryGroupKind.expense,
        colorHex: '#257de0',
      );

      expect(draft.problems().keys, [CategoryGroupField.name]);
    });

    test('a classificação neutra é só do app', () {
      final draft = CategoryGroupDraft(
        name: 'Outras trocas',
        kind: CategoryGroupKind.neutral,
        colorHex: '#9aa39e',
      );

      expect(draft.problems().keys, [CategoryGroupField.kind]);
    });

    test('recusa cor que não seja #rrggbb', () {
      final draft = CategoryGroupDraft(
        name: 'Pets',
        kind: CategoryGroupKind.expense,
        colorHex: 'azul',
      );

      expect(draft.problems().keys, [CategoryGroupField.color]);
    });
  });

  group('CategoryDraft', () {
    test(
      'tira os espaços e usa o ícone de caixa quando nenhum é escolhido',
      () {
        final draft = CategoryDraft(
          name: ' Ração ',
          groupId: 'g-pets',
          description: ' Ração e petiscos ',
        );

        expect(draft.name, 'Ração');
        expect(draft.description, 'Ração e petiscos');
        expect(draft.iconName, 'box');
        expect(draft.problems(), isEmpty);
      },
    );

    test('pede nome e classificação', () {
      final draft = CategoryDraft(name: '', groupId: '');

      expect(draft.problems().keys, [
        CategoryDraftField.name,
        CategoryDraftField.group,
      ]);
    });

    test('recusa descrição maior que o limite', () {
      final draft = CategoryDraft(
        name: 'Ração',
        groupId: 'g-pets',
        description: 'a' * (CategoryDraft.maxDescriptionLength + 1),
      );

      expect(draft.problems().keys, [CategoryDraftField.description]);
    });
  });

  group('SubcategoryDraft', () {
    test('aceita um nome simples', () {
      expect(SubcategoryDraft(name: ' Água ').name, 'Água');
      expect(SubcategoryDraft(name: 'Água').isValid, isTrue);
    });

    test('pede o nome', () {
      expect(SubcategoryDraft(name: ' ').problem, 'Dê um nome à subcategoria.');
    });
  });

  group('categorias usadas pelo app', () {
    const neutral = CategoryGroup(
      id: 'g-neutra',
      code: 'neutra',
      name: 'Neutra',
      kind: CategoryGroupKind.neutral,
      colorHex: '#9aa39e',
    );

    test('transferência, fatura, aplicação e resgate não saem do lugar', () {
      for (final code in ['transf', 'fatura', 'aplicacao', 'resgate']) {
        final category = Category(
          id: code,
          code: code,
          name: code,
          group: neutral,
        );

        expect(category.isManagedByApp, isTrue, reason: code);
      }
    });

    test('uma categoria comum e uma criada pela família saem do lugar', () {
      const mercado = Category(
        id: 'c1',
        code: 'mercado',
        name: 'Mercado',
        group: neutral,
      );
      const criada = Category(id: 'c2', name: 'Ração', group: neutral);

      expect(mercado.isManagedByApp, isFalse);
      expect(criada.isManagedByApp, isFalse);
    });

    test('só a classificação neutra não recebe categorias da família', () {
      expect(neutral.acceptsFamilyCategories, isFalse);
      expect(neutral.isDefault, isTrue);
    });
  });
}
