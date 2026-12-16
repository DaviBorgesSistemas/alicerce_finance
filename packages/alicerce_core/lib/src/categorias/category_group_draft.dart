import '../shared/hex_color.dart';
import 'category.dart';

/// O que a família preenche ao criar ou editar uma classificação, já limpo
/// (sem espaços sobrando).
final class CategoryGroupDraft {
  CategoryGroupDraft({
    required String name,
    required this.kind,
    required this.colorHex,
  }) : name = name.trim();

  /// Maior tamanho aceito para o nome, para caber nos cartões e legendas.
  static const maxNameLength = 40;

  final String name;

  /// Como os lançamentos contam nos totais. Escolhido ao criar; não muda
  /// depois, para os totais dos meses passados não mudarem sozinhos.
  final CategoryGroupKind kind;

  /// Cor da classificação, `#rrggbb`.
  final String colorHex;

  /// Problemas que impedem salvar, por campo, prontos para a tela. Vazio =
  /// pode salvar.
  Map<CategoryGroupField, String> problems() => {
    if (name.isEmpty)
      CategoryGroupField.name: 'Dê um nome à classificação.'
    else if (name.length > maxNameLength)
      CategoryGroupField.name: 'O nome pode ter até $maxNameLength letras.',
    if (kind == CategoryGroupKind.neutral)
      CategoryGroupField.kind:
          'A classificação neutra é só do Alicerce. Escolha entrada, '
          'saída ou investimento.',
    if (!isHexColor(colorHex)) CategoryGroupField.color: 'Escolha uma cor.',
  };

  bool get isValid => problems().isEmpty;
}

enum CategoryGroupField { name, kind, color }
