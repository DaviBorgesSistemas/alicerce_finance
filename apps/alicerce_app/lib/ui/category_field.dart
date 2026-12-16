import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'category_bubble.dart';
import 'category_picker.dart';

/// Campo de categoria do formulário: mostra a escolhida (ou o
/// [emptyLabel]) e abre o seletor ao clicar.
class CategoryField extends StatelessWidget {
  const CategoryField({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.emptyLabel = 'Sem categoria · escolher',
    this.errorText,
  });

  final List<CategoryOption> options;
  final CategoryOption? selected;
  final ValueChanged<CategoryOption> onChanged;
  final bool enabled;

  /// O que o campo diz enquanto nada foi escolhido.
  final String emptyLabel;

  /// Problema a mostrar embaixo do campo (ex.: "Escolha a categoria.").
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final picked = await showCategoryPicker(
      context,
      options: options,
      selectedId: selected?.id,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = this.selected;
    return InkWell(
      onTap: enabled ? () => _pick(context) : null,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Categoria',
          errorText: errorText,
        ),
        child: Row(
          spacing: 10,
          children: [
            CategoryBubble(category: selected, size: 26),
            Expanded(
              child: selected == null
                  ? Text(
                      emptyLabel,
                      style: AppTypography.body().copyWith(color: colors.muted),
                    )
                  : Text.rich(
                      TextSpan(
                        text: selected.name,
                        style: AppTypography.body(weight: FontWeight.w600),
                        children: [
                          TextSpan(
                            text: ' · ${selected.groupName}',
                            style: AppTypography.small().copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            Icon(LucideIcons.chevronDown, size: 18, color: colors.muted),
          ],
        ),
      ),
    );
  }
}
