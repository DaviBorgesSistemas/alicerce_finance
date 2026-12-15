import '../shared/money.dart';
import 'possession_type.dart';

/// O que a família preenche ao cadastrar ou editar um bem, já limpo (sem
/// espaços sobrando).
final class PossessionDraft {
  PossessionDraft({
    required String name,
    this.type = PossessionType.realEstate,
    this.value = Money.zero,
    this.ownerPersonId,
  }) : name = name.trim();

  final String name;
  final PossessionType type;

  /// Valor estimado de mercado.
  final Money value;

  /// Titular; `null` = da família.
  final String? ownerPersonId;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<PossessionField, String> problems() => {
    if (name.isEmpty) PossessionField.name: 'Descreva o bem.',
    if (value.isNegative)
      PossessionField.value: 'O valor não pode ser negativo.',
  };

  bool get isValid => problems().isEmpty;
}

enum PossessionField { name, value }
