import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

/// Um item da lista de contas ou de cartões (`.acc` do protótipo):
/// cabeçalho com a marca, o nome e os botões de editar e excluir; linhas de
/// valores; e, embaixo, as ações do item.
class ListEntry extends StatelessWidget {
  const ListEntry({
    super.key,
    required this.leading,
    required this.title,
    required this.itemName,
    required this.onEdit,
    required this.onDelete,
    required this.children,
    this.actions = const [],
  });

  final Widget leading;
  final Widget title;

  /// "conta", "cartão": completa os textos dos botões ("Editar conta").
  final String itemName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 14, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              leading,
              Expanded(child: title),
              IconButton(
                tooltip: 'Editar $itemName',
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Excluir $itemName',
                color: colors.negative,
                icon: const Icon(LucideIcons.trash2, size: 18),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: children,
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: colors.line2, height: 1),
            const SizedBox(height: 4),
            Wrap(spacing: 8, runSpacing: 4, children: actions),
          ],
        ],
      ),
    );
  }
}

/// Linha "rótulo à esquerda, valor à direita" de um item.
class EntryLine extends StatelessWidget {
  const EntryLine({super.key, required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    // Os dois lados encolhem e quebram de linha em vez de estourar (celular).
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 12,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.body().copyWith(color: context.colors.ink2),
          ),
        ),
        value,
      ],
    );
  }
}

/// Linha pequena e discreta de detalhes de um item (titular, datas).
class EntryMeta extends StatelessWidget {
  const EntryMeta({super.key, required this.start, this.end});

  final String start;

  /// Texto da direita; pode trazer um alerta (ex.: saldo desatualizado).
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      style: AppTypography.small().copyWith(color: context.colors.muted),
      // Wrap: cada lado fica com a largura que precisa e o da direita desce
      // para a linha de baixo se não couber (celular).
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 2,
        children: [
          Text(start, overflow: TextOverflow.ellipsis),
          ?end,
        ],
      ),
    );
  }
}
