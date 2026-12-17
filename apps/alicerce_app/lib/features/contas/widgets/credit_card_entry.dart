import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/card_chip.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/limit_meter.dart';
import '../../../ui/money_text.dart';
import '../statement_status_label.dart';
import 'list_entry.dart';

/// Um cartão na lista: chip, nome e final, limite e seu uso, fatura aberta,
/// fatura a pagar (se houver), fechamento, vencimento e a conta que paga.
class CreditCardEntry extends StatelessWidget {
  const CreditCardEntry({
    super.key,
    required this.card,
    required this.ownerName,
    required this.paymentAccountName,
    required this.usage,
    required this.onOpenStatement,
    required this.onEdit,
    required this.onDelete,
  });

  final CreditCard card;
  final String ownerName;

  /// `null` = conta que paga a fatura não definida.
  final String? paymentAccountName;

  final CardUsage usage;

  /// Abre a fatura do mês; recebe o mês da fatura escolhida.
  final ValueChanged<Month> onOpenStatement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final billingDays = card.billingDays;
    final openStatement = usage.openStatement;
    final statementToPay = usage.statementsToPay.firstOrNull;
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
      actions: [
        TextButton.icon(
          onPressed: () => onOpenStatement(openStatement.cycle.month),
          icon: const Icon(LucideIcons.receipt, size: 15),
          label: const Text('Ver fatura'),
        ),
        if (statementToPay != null)
          TextButton.icon(
            onPressed: () => onOpenStatement(statementToPay.cycle.month),
            icon: const Icon(LucideIcons.banknote, size: 15),
            label: const Text('Pagar fatura'),
          ),
      ],
      children: [
        if (card.variant != null)
          EntryMeta(start: 'Cartão ${card.variant!.label}'),
        EntryLine(label: 'Limite', value: MoneyText(card.limit, size: 15)),
        LimitMeter(usage: usage),
        EntryLine(
          label: 'Fatura aberta',
          value: MoneyText(openStatement.remaining, size: 15),
        ),
        EntryMeta(
          start:
              'fecha ${Formatters.date(openStatement.cycle.closingDate)}, '
              'vence ${Formatters.date(openStatement.cycle.dueDate)}',
        ),
        if (statementToPay != null)
          _StatementToPayLine(statement: statementToPay),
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
        Flexible(
          child: Text(
            'Sem conta para pagar a fatura',
            style: TextStyle(color: warning, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// "Fatura de janeiro · Atrasada ... R$ 800,00": a fatura fechada que
/// espera o pagamento.
class _StatementToPayLine extends StatelessWidget {
  const _StatementToPayLine({required this.statement});

  final CardStatement statement;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = statement.status;
    return EntryLine(
      label:
          'Fatura de ${Formatters.monthName(statement.cycle.month)} '
          '(${status.label.toLowerCase()}, vence '
          '${Formatters.date(statement.cycle.dueDate)})',
      value: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(status.icon, size: 14, color: status.colorIn(colors)),
          MoneyText(
            statement.remaining,
            size: 15,
            color: status == StatementStatus.overdue ? colors.negative : null,
          ),
        ],
      ),
    );
  }
}
