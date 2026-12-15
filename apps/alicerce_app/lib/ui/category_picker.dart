import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_sizes.dart';
import '../app/theme/app_typography.dart';
import 'category_icons.dart';
import 'side_panel.dart';

/// Uma categoria como o seletor mostra.
@immutable
class CategoryOption {
  const CategoryOption({
    required this.id,
    required this.name,
    required this.groupName,
    required this.groupColor,
    this.description = '',
    this.iconName = 'box',
  });

  final String id;
  final String name;
  final String description;
  final String iconName;

  /// Classificação (ex.: "Despesas obrigatórias") e sua cor.
  final String groupName;
  final Color groupColor;

  bool matches(String query) {
    final searchKey = normalizeForSearch(query);
    if (searchKey.isEmpty) return true;
    return [
      name,
      description,
      groupName,
    ].any((text) => normalizeForSearch(text).contains(searchKey));
  }
}

/// Abre o seletor num painel lateral e devolve a categoria escolhida, ou
/// `null` se o painel for fechado sem escolher.
Future<CategoryOption?> showCategoryPicker(
  BuildContext context, {
  required List<CategoryOption> options,
  String? selectedId,
  String title = 'Escolher categoria',
}) => showSidePanel<CategoryOption>(
  context,
  title: title,
  body: Builder(
    builder: (panelContext) => CategoryPicker(
      options: options,
      selectedId: selectedId,
      onSelected: (option) => Navigator.of(panelContext).pop(option),
    ),
  ),
);

/// Seletor de categoria com busca, agrupado por classificação. Digite para
/// filtrar; `Tab` e `Enter` escolhem pelo teclado.
class CategoryPicker extends StatefulWidget {
  const CategoryPicker({
    super.key,
    required this.options,
    required this.onSelected,
    this.selectedId,
    this.autofocus = true,
  });

  final List<CategoryOption> options;
  final ValueChanged<CategoryOption> onSelected;
  final String? selectedId;
  final bool autofocus;

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final visible = widget.options.where((o) => o.matches(_query)).toList();
    final groups = <String, List<CategoryOption>>{};
    for (final option in visible) {
      groups.putIfAbsent(option.groupName, () => []).add(option);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          autofocus: widget.autofocus,
          decoration: const InputDecoration(
            hintText: 'Buscar categoria',
            prefixIcon: Icon(LucideIcons.search, size: 18),
          ),
          onChanged: (text) => setState(() => _query = text),
          onSubmitted: (_) {
            if (visible.length == 1) widget.onSelected(visible.single);
          },
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Nenhuma categoria com "$_query".',
              textAlign: TextAlign.center,
              style: AppTypography.body().copyWith(color: colors.muted),
            ),
          ),
        for (final MapEntry(key: groupName, value: options) in groups.entries)
          _CategoryGroupSection(
            groupName: groupName,
            options: options,
            selectedId: widget.selectedId,
            onSelected: widget.onSelected,
          ),
      ],
    );
  }
}

class _CategoryGroupSection extends StatelessWidget {
  const _CategoryGroupSection({
    required this.groupName,
    required this.options,
    required this.selectedId,
    required this.onSelected,
  });

  final String groupName;
  final List<CategoryOption> options;
  final String? selectedId;
  final ValueChanged<CategoryOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
            child: Text(
              groupName.toUpperCase(),
              style: AppTypography.overline().copyWith(color: colors.muted),
            ),
          ),
          for (final option in options)
            _CategoryTile(
              option: option,
              isSelected: option.id == selectedId,
              onTap: () => onSelected(option),
            ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final CategoryOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: isSelected ? colors.accentSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: option.groupColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  categoryIcon(option.iconName),
                  size: 17,
                  color: option.groupColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.name,
                      style: AppTypography.body(weight: FontWeight.w600),
                    ),
                    if (option.description.isNotEmpty)
                      Text(
                        option.description,
                        style: AppTypography.small().copyWith(
                          color: colors.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(LucideIcons.check, size: 18, color: colors.forest2),
            ],
          ),
        ),
      ),
    );
  }
}
