/// O que a família preenche ao criar ou editar uma categoria, já limpo (sem
/// espaços sobrando).
final class CategoryDraft {
  CategoryDraft({
    required String name,
    required this.groupId,
    String description = '',
    this.iconName = defaultIconName,
  }) : name = name.trim(),
       description = description.trim();

  static const defaultIconName = 'box';
  static const maxNameLength = 40;
  static const maxDescriptionLength = 120;

  final String name;

  /// Classificação da categoria.
  final String groupId;

  /// O que entra nela: "Água, energia, gás, internet".
  final String description;

  /// Nome do ícone, como em `categories.icon`.
  final String iconName;

  /// Problemas que impedem salvar, por campo, prontos para a tela. Vazio =
  /// pode salvar.
  Map<CategoryDraftField, String> problems() => {
    if (name.isEmpty)
      CategoryDraftField.name: 'Dê um nome à categoria.'
    else if (name.length > maxNameLength)
      CategoryDraftField.name: 'O nome pode ter até $maxNameLength letras.',
    if (description.length > maxDescriptionLength)
      CategoryDraftField.description:
          'A descrição pode ter até $maxDescriptionLength letras.',
    if (groupId.isEmpty)
      CategoryDraftField.group: 'Escolha a classificação da categoria.',
  };

  bool get isValid => problems().isEmpty;
}

enum CategoryDraftField { name, description, group }
