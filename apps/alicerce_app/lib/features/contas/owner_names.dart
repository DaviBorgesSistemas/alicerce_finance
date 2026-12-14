import 'package:alicerce_core/alicerce_core.dart';

/// Nome do titular de uma conta ou cartão, para mostrar na lista.
///
/// Sem titular, a conta é da família toda ("Conjunta"). Titular que não
/// está mais na lista aparece como "Titular removido".
String ownerNameOf(String? ownerPersonId, List<Person> people) {
  if (ownerPersonId == null) return 'Conjunta';
  for (final person in people) {
    if (person.id == ownerPersonId) return person.name;
  }
  return 'Titular removido';
}
