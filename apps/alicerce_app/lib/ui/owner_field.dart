import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

/// Primeiro titular da família: o titular sugerido num cadastro novo.
String? firstHolderId(List<Person> people) {
  for (final person in people) {
    if (person.isHolder) return person.id;
  }
  return null;
}

/// Escolha do titular entre os titulares da família, ou nenhum
/// ([noOwnerLabel], ex.: "Conjunta").
class OwnerField extends StatelessWidget {
  const OwnerField({
    super.key,
    required this.people,
    required this.ownerPersonId,
    required this.noOwnerLabel,
    required this.onChanged,
    this.enabled = true,
    this.label = 'Titular',
  });

  final List<Person> people;
  final String? ownerPersonId;
  final String noOwnerLabel;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  /// O rótulo do campo: "Titular", "Segurado".
  final String label;

  @override
  Widget build(BuildContext context) {
    final holders = [
      for (final person in people)
        if (person.isHolder) person,
    ];
    final isKnownOwner = holders.any((holder) => holder.id == ownerPersonId);
    return DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: isKnownOwner ? ownerPersonId : null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final holder in holders)
          DropdownMenuItem(value: holder.id, child: Text(holder.name)),
        DropdownMenuItem(child: Text(noOwnerLabel)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
