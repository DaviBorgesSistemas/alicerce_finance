import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/bank_badge.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../account_type_label.dart';
import 'list_entry.dart';

/// Uma conta na lista: selo, nome, saldo, titular e data do saldo.
class AccountEntry extends StatelessWidget {
  const AccountEntry({
    super.key,
    required this.account,
    required this.ownerName,
    required this.isBalanceStale,
    required this.onEdit,
    required this.onDelete,
    required this.onUpdateBalance,
  });

  final Account account;
  final String ownerName;

  /// Saldo não atualizado há mais de 30 dias: a data aparece em alerta.
  final bool isBalanceStale;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUpdateBalance;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListEntry(
      leading: BankBadge(
        colorHex: account.colorHex,
        initials: account.initials,
      ),
      title: Text(
        account.displayName,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.cardTitle().copyWith(color: colors.ink),
      ),
      itemName: 'conta',
      onEdit: onEdit,
      onDelete: onDelete,
      actions: [
        TextButton.icon(
          onPressed: onUpdateBalance,
          icon: const Icon(LucideIcons.refreshCw, size: 15),
          label: const Text('Atualizar saldo'),
        ),
      ],
      children: [
        EntryLine(
          label: account.type.label,
          value: MoneyText(account.balance, size: 15, tone: MoneyTone.signed),
        ),
        EntryMeta(
          start: ownerName.toUpperCase(),
          end: _BalanceDate(
            updatedAt: account.balanceUpdatedAt,
            isStale: isBalanceStale,
          ),
        ),
      ],
    );
  }
}

/// "Saldo de 10/12/2026", em alerta (cor e ícone) quando desatualizado.
class _BalanceDate extends StatelessWidget {
  const _BalanceDate({required this.updatedAt, required this.isStale});

  final DateTime? updatedAt;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    final updatedAt = this.updatedAt;
    final text = updatedAt == null
        ? 'Saldo nunca atualizado'
        : 'Saldo de ${Formatters.date(updatedAt.toLocal())}';
    if (!isStale) return Text(text);

    final warning = context.colors.warning;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(LucideIcons.clock, size: 13, color: warning),
        Text(
          '$text · desatualizado',
          style: TextStyle(color: warning, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
