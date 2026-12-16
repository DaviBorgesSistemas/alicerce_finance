import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'transaction_table_layout.dart';

/// Cabeçalho da tabela: "selecionar todos" e os títulos das colunas. Os
/// ordenáveis (categoria, data, estabelecimento, valor) alternam a ordem
/// ao clicar.
class TransactionTableHeader extends StatelessWidget {
  const TransactionTableHeader({
    super.key,
    required this.layout,
    required this.sort,
    required this.onSort,
    required this.areAllSelected,
    required this.onSelectAll,
  });

  final TransactionTableLayout layout;
  final TransactionSort sort;
  final ValueChanged<TransactionSortKey> onSort;
  final bool areAllSelected;
  final ValueChanged<bool> onSelectAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget sortable(
      TransactionSortKey key,
      String label, {
      bool end = false,
      IconData? icon,
    }) => _SortableTitle(
      label: label,
      icon: icon,
      isActive: sort.key == key,
      isAscending: sort.isAscending,
      alignEnd: end,
      onTap: () => onSort(key),
    );

    return Container(
      padding: TransactionTableLayout.horizontalPadding,
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.symmetric(horizontal: BorderSide(color: colors.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: TransactionTableLayout.checkboxWidth,
            child: Checkbox(
              value: areAllSelected,
              semanticLabel: 'Selecionar todos os exibidos',
              onChanged: (value) => onSelectAll(value ?? false),
            ),
          ),
          SizedBox(
            width: TransactionTableLayout.categoryWidth,
            child: sortable(
              TransactionSortKey.category,
              'Categoria',
              icon: LucideIcons.tag,
            ),
          ),
          SizedBox(
            width: TransactionTableLayout.dateWidth,
            child: sortable(TransactionSortKey.date, 'Data'),
          ),
          Expanded(
            flex: TransactionTableLayout.merchantFlex,
            child: sortable(TransactionSortKey.merchant, 'Estabelecimento'),
          ),
          if (!layout.isCompact) ...[
            const Expanded(
              flex: TransactionTableLayout.descriptionFlex,
              child: _Title('Descrição'),
            ),
            const Expanded(
              flex: TransactionTableLayout.meansFlex,
              child: _Title('Conta ou cartão'),
            ),
            const Expanded(
              flex: TransactionTableLayout.tagsFlex,
              child: _Title('Tags'),
            ),
          ],
          SizedBox(
            width: TransactionTableLayout.amountWidth,
            child: sortable(TransactionSortKey.amount, 'Valor', end: true),
          ),
          const SizedBox(width: TransactionTableLayout.actionsWidth),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.overline().copyWith(color: context.colors.muted),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _SortableTitle extends StatelessWidget {
  const _SortableTitle({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isAscending,
    required this.alignEnd,
    required this.onTap,
  });

  final String label;

  /// No lugar do texto, quando a coluna é estreita demais para ele.
  final IconData? icon;
  final bool isActive;
  final bool isAscending;
  final bool alignEnd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final order = isAscending ? 'crescente' : 'decrescente';
    return Semantics(
      button: true,
      label: isActive
          ? 'Ordenado por $label, $order. Clique para inverter.'
          : 'Ordenar por $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          spacing: 4,
          children: [
            if (icon case final icon?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Icon(icon, size: 14, color: colors.muted),
              )
            else
              Flexible(child: _Title(label)),
            Icon(
              isActive
                  ? (isAscending ? LucideIcons.arrowUp : LucideIcons.arrowDown)
                  : LucideIcons.chevronsUpDown,
              size: 13,
              color: isActive ? colors.forest2 : colors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
