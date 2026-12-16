import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

/// Campo opcional de subcategoria do formulário de lançamento (LAN-20).
/// Só aparece quando a categoria escolhida tem subcategorias.
///
/// A subcategoria arquivada em que o lançamento já está continua na lista,
/// para a edição não apagá-la sem querer.
class SubcategoryField extends StatelessWidget {
  const SubcategoryField({
    super.key,
    required this.subcategories,
    required this.selectedId,
    required this.onChanged,
    this.enabled = true,
  });

  /// As subcategorias da categoria escolhida, na ordem do cadastro.
  final List<Subcategory> subcategories;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final choices = [
      for (final subcategory in subcategories)
        if (!subcategory.isArchived || subcategory.id == selectedId)
          subcategory,
    ];
    if (choices.isEmpty) return const SizedBox.shrink();
    return DropdownButtonFormField<String?>(
      initialValue: choices.any((s) => s.id == selectedId) ? selectedId : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Subcategoria (opcional)'),
      items: [
        const DropdownMenuItem(child: Text('Sem subcategoria')),
        for (final subcategory in choices)
          DropdownMenuItem(
            value: subcategory.id,
            child: Text(
              subcategory.isArchived
                  ? '${subcategory.name} (arquivada)'
                  : subcategory.name,
            ),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
