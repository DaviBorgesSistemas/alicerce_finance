import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/card_chip.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import 'list_entry.dart';

/// Um cartão na lista: chip, nome e final, limite, fechamento, vencimento
/// e a conta que paga a fatura.
class CreditCardEntry extends StatelessWidget {
  const CreditCardEntry({
    super.key,
    required this.card,
    required this.ownerName,
    required this.paymentAccountName,
    required this.nextStatement,
    required this.onEdit,
    required this.onDelete,
  });

  final CreditCard card;
  final String ownerName;

  /// `null` = conta que paga a fatura não definida.
  final String? paymentAccountName;

  /// A fatura em que entra uma compra feita hoje.
  final StatementCycle nextStatement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final billingDays = card.billingDays;
    return ListEntry(
      leading: CardChip(colorHex: card.colorHex),
      title: Text.rich(
        TextSpan(
          text: card.name,
          children: [
            TextSpan(
              text: '  •••• ${card.lastFourDigits}',
              style: AppTypography.body().copyWith(color: colors.muted),
            ),
          ],
        ),
        overflow: TextOverflow.ellipsis,
        style: AppTypography.cardTitle().copyWith(color: colors.ink),
      ),
      itemName: 'cartão',
      onEdit: onEdit,
      onDelete: onDelete,
      children: [
        EntryLine(label: 'Limite', value: MoneyText(card.limit, size: 15)),
        EntryLine(
          label: 'Fatura aberta',
          value: Text(
            'fecha ${Formatters.date(nextStatement.closingDate)}, '
            'vence ${Formatters.date(nextStatement.dueDate)}',
            style: AppTypography.number(size: 13).copyWith(color: colors.ink2),
          ),
        ),
        EntryMeta(
          start:
              '${ownerName.toUpperCase()} · fecha dia ${billingDays.closingDay}, '
              'vence dia ${billingDays.dueDay}',
          end: _PaymentAccount(name: paymentAccountName),
        ),
      ],
    );
  }
}

/// "Paga com Nubank", ou o alerta de que falta escolher a conta.
class _PaymentAccount extends StatelessWidget {
  const _PaymentAccount({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    if (name != null) return Text('Paga com $name');

    final warning = context.colors.warning;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(LucideIcons.circleAlert, size: 13, color: warning),
        Text(
          'Sem conta para pagar a fatura',
          style: TextStyle(color: warning, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
