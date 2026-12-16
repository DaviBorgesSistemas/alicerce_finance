import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_icons.dart';

/// Escolha do ícone de uma categoria entre os disponíveis. Um ícone que não
/// está na lista (ex.: de um backup) aparece como primeira opção, para não
/// se perder ao editar.
class IconChoiceGrid extends StatelessWidget {
  const IconChoiceGrid({
    super.key,
    required this.selectedName,
    required this.color,
    required this.onSelected,
    this.enabled = true,
  });

  final String selectedName;

  /// Cor da classificação da categoria, usada no ícone escolhido.
  final Color color;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final names = [
      if (!categoryIconLabels.containsKey(selectedName)) selectedName,
      ...categoryIconLabels.keys,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Ícone',
          style: AppTypography.small().copyWith(color: colors.ink2),
        ),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final name in names)
              _IconChoice(
                name: name,
                label: categoryIconLabels[name] ?? 'Ícone atual',
                isSelected: name == selectedName,
                color: color,
                onPressed: enabled ? () => onSelected(name) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.name,
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onPressed,
  });

  final String name;
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: isSelected,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        constraints: const BoxConstraints.tightFor(
          width: AppSizes.minimumTapTarget,
          height: AppSizes.minimumTapTarget,
        ),
        padding: EdgeInsets.zero,
        icon: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.16) : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : colors.line,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Icon(
            categoryIcon(name),
            size: 19,
            color: isSelected ? color : colors.ink2,
          ),
        ),
      ),
    );
  }
}
