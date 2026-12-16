/// O nome de uma subcategoria nova ou editada, já limpo.
final class SubcategoryDraft {
  SubcategoryDraft({required String name}) : name = name.trim();

  static const maxNameLength = 40;

  final String name;

  /// Mensagem pronta para a tela; `null` = pode salvar.
  String? get problem {
    if (name.isEmpty) return 'Dê um nome à subcategoria.';
    if (name.length > maxNameLength) {
      return 'O nome pode ter até $maxNameLength letras.';
    }
    return null;
  }

  bool get isValid => problem == null;
}
