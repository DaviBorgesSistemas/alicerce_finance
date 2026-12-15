import '../shared/money.dart';
import 'possession_draft.dart';
import 'possession_type.dart';

/// Um bem da família: imóvel, veículo ou outro, com o valor estimado.
final class Possession {
  const Possession({
    required this.id,
    required this.type,
    required this.name,
    required this.value,
    this.ownerPersonId,
  });

  final String id;
  final PossessionType type;

  /// "Apartamento", "Carro".
  final String name;
  final Money value;

  /// Titular; `null` = da família.
  final String? ownerPersonId;

  /// Os dados editáveis, para abrir o formulário de edição.
  PossessionDraft toDraft() => PossessionDraft(
    name: name,
    type: type,
    value: value,
    ownerPersonId: ownerPersonId,
  );
}
