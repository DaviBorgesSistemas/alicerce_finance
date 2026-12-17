import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../payment_means_option.dart';
import 'payment_means_label.dart';
import 'transaction_badges.dart';
import 'transaction_table_layout.dart';

/// Uma linha da tabela de lançamentos. Clicar na linha abre a edição.
class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.transaction,
    required this.category,
    required this.means,
    required this.layout,
    required this.isSelected,
    required this.onSelectedChanged,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onAddTag,
    this.onPickCategory,
  });

  final Transaction transaction;

  /// `null` = sem categoria.
  final CategoryOption? category;

  /// `null` = conta ou cartão excluídos.
  final PaymentMeansOption? means;
  final TransactionTableLayout layout;
  final bool isSelected;
  final ValueChanged<bool> onSelectedChanged;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onAddTag;

  /// `null` na transferência: a categoria dela é sempre a neutra.
  final VoidCallback? onPickCategory;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (layout.isCards) {
      return _TransactionCard(
        transaction: transaction,
        category: category,
        means: means,
        onEdit: onEdit,
        onPickCategory: onPickCategory,
      );
    }
    return Material(
      color: isSelected ? colors.accentSoft : colors.surface,
      child: InkWell(
        onTap: onEdit,
        child: Container(
          height: TransactionTableLayout.rowHeight,
          padding: TransactionTableLayout.horizontalPadding,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            children: [
              _SelectCell(
                label: 'Selecionar ${transaction.title}',
                isSelected: isSelected,
                onChanged: onSelectedChanged,
              ),
              SizedBox(
                width: TransactionTableLayout.categoryWidth,
                child: _CategoryButton(
                  category: category,
                  onPressed: onPickCategory,
                ),
              ),
              SizedBox(
                width: TransactionTableLayout.dateWidth,
                child: Text(
                  Formatters.date(transaction.date),
                  style: AppTypography.number(size: 13),
                ),
              ),
              Expanded(
                flex: TransactionTableLayout.merchantFlex,
                child: _MainText(
                  transaction: transaction,
                  means: means,
                  isCompact: layout.isCompact,
                ),
              ),
              if (!layout.isCompact) ...[
                Expanded(
                  flex: TransactionTableLayout.descriptionFlex,
                  // Sem estabelecimento, a descrição já é o texto principal.
                  child: _SecondaryText(
                    transaction.merchant.isEmpty ? '' : transaction.description,
                  ),
                ),
                Expanded(
                  flex: TransactionTableLayout.meansFlex,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PaymentMeansLabel(option: means),
                  ),
                ),
                Expanded(
                  flex: TransactionTableLayout.tagsFlex,
                  child: TagChips(tags: transaction.tags, onAdd: onAddTag),
                ),
              ],
              _AmountCell(amount: transaction.amount),
              SizedBox(
                width: TransactionTableLayout.actionsWidth,
                child: _RowActions(
                  onDuplicate: onDuplicate,
                  onEdit: onEdit,
                  onDelete: onDelete,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectCell extends StatelessWidget {
  const _SelectCell({
    required this.label,
    required this.isSelected,
    required this.onChanged,
  });

  final String label;
  final bool isSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: TransactionTableLayout.checkboxWidth,
      child: Checkbox(
        value: isSelected,
        semanticLabel: label,
        onChanged: (value) => onChanged(value ?? false),
      ),
    );
  }
}

/// Valor com sinal e cor (verde entrada, vermelho saída), alinhado à direita.
class _AmountCell extends StatelessWidget {
  const _AmountCell({required this.amount});

  final Money amount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: TransactionTableLayout.amountWidth,
      child: Align(
        alignment: Alignment.centerRight,
        child: MoneyText(amount, tone: MoneyTone.signed, size: 14.5),
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.category, required this.onPressed});

  final CategoryOption? category;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final name = category?.name ?? 'Sem categoria';
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: onPressed == null ? name : '$name · trocar categoria',
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: CategoryBubble(category: category),
          ),
        ),
      ),
    );
  }
}

/// Estabelecimento (ou descrição) com as marcas de parcela e
/// transferência; no layout compacto, descrição e conta embaixo.
class _MainText extends StatelessWidget {
  const _MainText({
    required this.transaction,
    required this.means,
    required this.isCompact,
  });

  final Transaction transaction;
  final PaymentMeansOption? means;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final installment = transaction.installment;
    final details = [
      if (transaction.merchant.isNotEmpty) transaction.description,
      means?.label ?? 'Conta ou cartão excluído',
    ].where((text) => text.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  transaction.title,
                  style: AppTypography.body(weight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (installment != null)
                InstallmentBadge(label: installment.label),
              if (transaction.isStatementPayment)
                const StatementPaymentBadge()
              else if (transaction.isTransfer)
                const TransferBadge(),
            ],
          ),
          if (isCompact)
            Text(
              details,
              style: AppTypography.small().copyWith(color: colors.muted),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

class _SecondaryText extends StatelessWidget {
  const _SecondaryText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Text(
        text,
        style: AppTypography.body().copyWith(color: context.colors.ink2),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _RowActions extends StatelessWidget {
  const _RowActions({
    required this.onDuplicate,
    required this.onEdit,
    required this.onDelete,
  });

  final VoidCallback onDuplicate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          tooltip: 'Duplicar lançamento',
          icon: const Icon(LucideIcons.copy, size: 17),
          onPressed: onDuplicate,
        ),
        IconButton(
          tooltip: 'Editar lançamento',
          icon: const Icon(LucideIcons.pencil, size: 17),
          onPressed: onEdit,
        ),
        IconButton(
          tooltip: 'Excluir lançamento',
          color: context.colors.negative,
          icon: const Icon(LucideIcons.trash2, size: 17),
          onPressed: onDelete,
        ),
      ],
    );
  }
}

/// O lançamento como cartão (celular): categoria, estabelecimento com a
/// conta embaixo, e valor com a data. Tocar abre a edição, que também tem
/// duplicar e excluir.
class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.category,
    required this.means,
    required this.onEdit,
    required this.onPickCategory,
  });

  final Transaction transaction;
  final CategoryOption? category;
  final PaymentMeansOption? means;
  final VoidCallback onEdit;
  final VoidCallback? onPickCategory;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      child: InkWell(
        onTap: onEdit,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            children: [
              _CategoryButton(category: category, onPressed: onPickCategory),
              const SizedBox(width: 6),
              Expanded(
                child: _MainText(
                  transaction: transaction,
                  means: means,
                  isCompact: true,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 2,
                children: [
                  MoneyText(
                    transaction.amount,
                    tone: MoneyTone.signed,
                    size: 14.5,
                  ),
                  Text(
                    Formatters.date(transaction.date),
                    style: AppTypography.number(
                      size: 12,
                    ).copyWith(color: colors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
