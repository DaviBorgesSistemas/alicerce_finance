import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/notice_banner.dart';
import '../../../ui/skeleton_lines.dart';
import '../patrimonio_providers.dart';
import '../possession_presentation.dart';
import 'debt_form.dart';
import '../../../ui/section_bubble.dart';

/// "Financiamentos e dívidas" (PAT-03): saldo devedor, parcela e
/// vencimento de cada uma, e o aviso das que ainda estão sem saldo
/// (PAT-04).
class DebtsCard extends ConsumerWidget {
  const DebtsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debts = ref.watch(debtsProvider);
    final Widget content;
    if (debts.hasError) {
      content = LoadError(
        message: 'Não foi possível carregar as dívidas.',
        onRetry: () => ref.invalidate(debtsProvider),
      );
    } else if (debts.value case final loaded?) {
      content = loaded.isEmpty
          ? EmptyState(
              icon: LucideIcons.receipt,
              message:
                  'Nenhum financiamento ou dívida registrado.\nCadastre para '
                  'saber quanto falta pagar e ver as parcelas na Agenda.',
              action: FilledButton.icon(
                onPressed: () => showDebtForm(context),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Adicionar dívida'),
              ),
            )
          : _DebtList(debts: loaded);
    } else {
      content = const SkeletonLines();
    }
    return AppCard(
      title: 'Financiamentos e dívidas',
      trailing: OutlinedButton.icon(
        onPressed: () => showDebtForm(context),
        icon: const Icon(LucideIcons.plus, size: 16),
        label: const Text('Adicionar dívida'),
      ),
      child: content,
    );
  }
}

class _DebtList extends StatelessWidget {
  const _DebtList({required this.debts});

  final List<Debt> debts;

  @override
  Widget build(BuildContext context) {
    final missing = [
      for (final debt in debts)
        if (debt.isMissingBalance) debt,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final debt in debts) _DebtRow(debt: debt),
        if (missing.isNotEmpty)
          NoticeBanner(
            icon: LucideIcons.info,
            message:
                'Informe o saldo devedor de ${missing.first.name}'
                '${missing.length > 1 ? ' e de mais ${missing.length - 1}' : ''}'
                ' para o patrimônio líquido ficar certo.',
            action: TextButton(
              onPressed: () => showDebtForm(context, existing: missing.first),
              child: const Text('Informar saldo'),
            ),
          ),
      ],
    );
  }
}

class _DebtRow extends StatelessWidget {
  const _DebtRow({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: 12,
      children: [
        SectionBubble(icon: debtIconOf(debt.type)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                debt.name,
                style: AppTypography.body(weight: FontWeight.w600),
              ),
              Text(
                _details(),
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            MoneyText(debt.balance, size: 15),
            Text(
              'saldo devedor',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ],
        ),
        IconButton(
          tooltip: 'Editar ${debt.name}',
          onPressed: () => showDebtForm(context, existing: debt),
          icon: const Icon(LucideIcons.pencil, size: 18),
        ),
      ],
    );
  }

  /// "Financiamento · Banco do Brasil · parcela R$ 890,00 todo dia 10 · 36
  /// restantes"; o que não foi informado fica de fora.
  String _details() {
    final remaining = debt.remainingInstallments;
    final dueDay = debt.dueDay;
    return [
      debt.type.label,
      if (debt.institution.isNotEmpty) debt.institution,
      'parcela ${Formatters.money(debt.installment)}'
          '${dueDay == null ? '' : ' todo dia $dueDay'}',
      if (remaining != null && remaining > 0) '$remaining restantes',
    ].join(' · ');
  }
}
