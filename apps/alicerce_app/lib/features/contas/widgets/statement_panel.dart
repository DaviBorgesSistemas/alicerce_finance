import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/skeleton_lines.dart';
import '../../../ui/summary_box.dart';
import '../contas_providers.dart';
import '../statement_status_label.dart';
import 'pay_statement_form.dart';

/// Abre o painel da fatura de [month] do [card]: as compras, os
/// pagamentos e o botão de pagar. As setas trocam de fatura.
Future<void> showStatementPanel(
  BuildContext context, {
  required CreditCard card,
  required Month month,
}) => showSidePanel<void>(
  context,
  title: 'Fatura · ${card.name}',
  width: 520,
  body: _StatementView(card: card, initialMonth: month),
);

class _StatementView extends ConsumerStatefulWidget {
  const _StatementView({required this.card, required this.initialMonth});

  final CreditCard card;
  final Month initialMonth;

  @override
  ConsumerState<_StatementView> createState() => _StatementViewState();
}

class _StatementViewState extends ConsumerState<_StatementView> {
  late Month _month = widget.initialMonth;

  @override
  Widget build(BuildContext context) {
    final key = (cardId: widget.card.id, month: _month);
    final transactions = ref.watch(statementTransactionsProvider(key));
    final totals = ref.watch(statementTotalsProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final today = ref.watch(clockProvider)();

    final statement = _statementOf(totals.value, today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _MonthSwitcher(
          month: _month,
          onPrevious: () => setState(() => _month = _month.previous),
          onNext: () => setState(() => _month = _month.next),
        ),
        _StatementSummary(
          statement: statement,
          canPay: statement.remaining.isPositive && accounts.isNotEmpty,
          onPay: () => showPayStatementForm(
            context,
            card: widget.card,
            statement: statement,
            accounts: accounts,
          ),
        ),
        switch (transactions) {
          AsyncError() => LoadError(
            message: 'Não foi possível carregar a fatura.',
            onRetry: () => ref.invalidate(statementTransactionsProvider(key)),
          ),
          AsyncData(:final value) when value.isEmpty => const EmptyState(
            icon: LucideIcons.receipt,
            message:
                'Nenhuma compra nesta fatura.\nAs compras no cartão entram '
                'na fatura pelo dia de fechamento.',
          ),
          AsyncData(:final value) => _StatementLines(transactions: value),
          _ => const SkeletonLines(),
        },
      ],
    );
  }

  CardStatement _statementOf(List<StatementTotals>? all, DateTime today) {
    final cycle = widget.card.billingDays.cycleOf(_month);
    final total = all
        ?.where((t) => t.cardId == widget.card.id && t.month == _month)
        .firstOrNull;
    if (total == null) return CardStatement.empty(cycle, today: today);
    return CardStatement(
      cycle: cycle,
      charged: total.charged,
      paid: total.paid,
      today: today,
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final Month month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Fatura anterior',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: onPrevious,
        ),
        Expanded(
          child: Text(
            'Fatura de ${Formatters.month(month)}',
            textAlign: TextAlign.center,
            style: AppTypography.cardTitle(),
          ),
        ),
        IconButton(
          tooltip: 'Próxima fatura',
          icon: const Icon(LucideIcons.chevronRight),
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _StatementSummary extends StatelessWidget {
  const _StatementSummary({
    required this.statement,
    required this.canPay,
    required this.onPay,
  });

  final CardStatement statement;
  final bool canPay;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = statement.status;
    final cycle = statement.cycle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryBox(
          lines: [
            (
              label: 'Situação',
              value: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(status.icon, size: 16, color: status.colorIn(colors)),
                  Text(
                    status.label,
                    style: AppTypography.body(
                      weight: FontWeight.w700,
                    ).copyWith(color: status.colorIn(colors)),
                  ),
                ],
              ),
            ),
            (
              label:
                  'Compras de ${Formatters.date(cycle.firstPurchaseDay)} '
                  'a ${Formatters.date(cycle.closingDate)}',
              value: MoneyText(statement.charged, size: 15),
            ),
            (label: 'Já pago', value: MoneyText(statement.paid, size: 15)),
            (
              label: 'Falta pagar · vence ${Formatters.date(cycle.dueDate)}',
              value: MoneyText(
                statement.remaining,
                size: 16,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (canPay)
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: onPay,
              icon: const Icon(LucideIcons.banknote, size: 18),
              label: const Text('Pagar fatura'),
            ),
          ),
      ],
    );
  }
}

class _StatementLines extends StatelessWidget {
  const _StatementLines({required this.transactions});

  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        for (final transaction in transactions)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.line)),
            ),
            child: Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 52,
                  child: Text(
                    Formatters.dayAndMonth(transaction.date),
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
                ),
                Expanded(
                  child: Text(
                    transaction.isStatementPayment
                        ? 'Pagamento da fatura'
                        : transaction.title,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (transaction.installment case final installment?)
                  Text(
                    installment.label,
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
                MoneyText(transaction.amount, tone: MoneyTone.signed),
              ],
            ),
          ),
      ],
    );
  }
}
