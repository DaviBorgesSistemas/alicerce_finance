import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../payment_means_option.dart';

/// Filtros da tabela: busca, classificação, categoria, conta ou cartão,
/// tipo e "sem categoria". Cada mudança vale na hora.
class FilterBar extends StatefulWidget {
  const FilterBar({
    super.key,
    required this.filter,
    required this.categories,
    required this.meansOptions,
    required this.onChanged,
    required this.onClear,
  });

  final TransactionFilter filter;
  final List<Category> categories;
  final List<PaymentMeansOption> meansOptions;
  final ValueChanged<TransactionFilter> onChanged;
  final VoidCallback onClear;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  late final _search = TextEditingController(text: widget.filter.text);

  @override
  void didUpdateWidget(FilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // "Limpar filtros" apaga também o texto digitado.
    if (widget.filter.text != _search.text) _search.text = widget.filter.text;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<CategoryGroup> get _groups {
    final byId = <String, CategoryGroup>{};
    for (final category in widget.categories) {
      byId.putIfAbsent(category.group.id, () => category.group);
    }
    return byId.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    void update(TransactionFilter changed) => widget.onChanged(changed);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 300,
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Buscar estabelecimento, descrição, tag…',
                prefixIcon: Icon(LucideIcons.search, size: 18),
              ),
              onChanged: (text) => update(filter.copyWith(text: text)),
            ),
          ),
          _FilterDropdown<String>(
            label: 'Classificação',
            allLabel: 'Todas',
            value: filter.groupId,
            items: {for (final group in _groups) group.id: group.name},
            onChanged: (id) => update(filter.copyWith(groupId: () => id)),
          ),
          _FilterDropdown<String>(
            label: 'Categoria',
            allLabel: 'Todas',
            value: filter.categoryId,
            items: {
              for (final category in widget.categories)
                if (!category.isArchived) category.id: category.name,
            },
            onChanged: (id) => update(filter.copyWith(categoryId: () => id)),
          ),
          _FilterDropdown<String>(
            label: 'Conta ou cartão',
            allLabel: 'Todos',
            value: filter.meansId,
            items: {
              for (final option in widget.meansOptions)
                option.means.id: option.label,
            },
            onChanged: (id) => update(filter.copyWith(meansId: () => id)),
          ),
          _FilterDropdown<TransactionDirection>(
            label: 'Tipo',
            allLabel: 'Entradas e saídas',
            value: filter.direction,
            items: const {
              TransactionDirection.income: 'Só entradas',
              TransactionDirection.expense: 'Só saídas',
            },
            onChanged: (direction) =>
                update(filter.copyWith(direction: () => direction)),
          ),
          FilterChip(
            label: const Text('Sem categoria'),
            selected: filter.onlyUncategorized,
            onSelected: (isOn) =>
                update(filter.copyWith(onlyUncategorized: isOn)),
          ),
          TextButton.icon(
            onPressed: filter.isActive ? widget.onClear : null,
            icon: const Icon(LucideIcons.x, size: 16),
            label: const Text('Limpar filtros'),
          ),
        ],
      ),
    );
  }
}

/// Lista de escolha de um filtro; a primeira opção ([allLabel]) desliga o
/// filtro.
class _FilterDropdown<T extends Object> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.allLabel,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String allLabel;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final isKnown = value == null || items.containsKey(value);
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<T?>(
        // Recria o campo quando o filtro é limpo por fora.
        key: ValueKey(value),
        isExpanded: true,
        initialValue: isKnown ? value : null,
        decoration: InputDecoration(
          labelText: label,
          fillColor: value == null ? null : context.colors.accentSoft,
        ),
        items: [
          DropdownMenuItem(child: Text(allLabel)),
          for (final MapEntry(key: id, value: name) in items.entries)
            DropdownMenuItem(
              value: id,
              child: Text(name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
