import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/bank_badge.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import 'investment_form.dart';
import 'movement_form.dart';

/// A carteira em tabela (INV-08): produto, classe, categoria, liquidez,
/// instituição, saldo, parte da carteira e objetivo, que se troca na própria
/// linha. Em janelas estreitas a tabela rola para o lado.
class InvestmentsTable extends ConsumerWidget {
  const InvestmentsTable({
    super.key,
    required this.portfolio,
    required this.accounts,
  });

  final InvestmentPortfolio portfolio;
  final List<Account> accounts;

  static const _columnWidths = <int, TableColumnWidth>{
    0: FixedColumnWidth(190),
    1: FixedColumnWidth(110),
    2: FixedColumnWidth(120),
    3: FixedColumnWidth(110),
    4: FixedColumnWidth(150),
    5: FixedColumnWidth(120),
    6: FixedColumnWidth(90),
    7: FixedColumnWidth(220),
    8: FixedColumnWidth(250),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final accountsById = {for (final account in accounts) account.id: account};
    final header = AppTypography.small(
      weight: FontWeight.w700,
    ).copyWith(color: colors.muted);
    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Table(
            columnWidths: _columnWidths,
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  _Cell('Produto', style: header),
                  _Cell('Classe', style: header),
                  _Cell('Categoria', style: header),
                  _Cell('Liquidez', style: header),
                  _Cell('Instituição', style: header),
                  _Cell('Saldo', style: header, alignEnd: true),
                  _Cell('% da carteira', style: header, alignEnd: true),
                  _Cell('Objetivo', style: header),
                  const SizedBox.shrink(),
                ],
              ),
              for (final investment in portfolio.byBalance)
                _row(context, ref, investment, accountsById),
            ],
          ),
        ),
      ),
    );
  }

  TableRow _row(
    BuildContext context,
    WidgetRef ref,
    Investment investment,
    Map<String, Account> accountsById,
  ) {
    final colors = context.colors;
    final body = AppTypography.small().copyWith(color: colors.ink2);
    final account = accountsById[investment.accountId];
    final share = portfolio.total.isPositive
        ? investment.balance.cents / portfolio.total.cents
        : 0.0;
    return TableRow(
      key: ValueKey(investment.id),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      children: [
        _Cell(
          investment.product,
          style: AppTypography.small(
            weight: FontWeight.w700,
          ).copyWith(color: colors.ink),
        ),
        _Cell(investment.assetClass.label, style: body),
        _Cell(investment.category.label, style: body),
        _Cell(investment.liquidity.label, style: body),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: account == null
              ? Text('—', style: body)
              : Row(
                  spacing: 8,
                  children: [
                    BankBadge(
                      colorHex: account.colorHex,
                      initials: account.initials,
                      size: 24,
                    ),
                    Expanded(
                      child: Text(
                        account.institution,
                        overflow: TextOverflow.ellipsis,
                        style: body,
                      ),
                    ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Align(
            alignment: Alignment.centerRight,
            child: MoneyText(investment.balance, size: 13.5),
          ),
        ),
        _Cell(Formatters.percentPrecise(share), style: body, alignEnd: true),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
          child: _GoalSelect(investment: investment),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: () => showMovementForm(
                context,
                investment: investment,
                accounts: accounts,
              ),
              icon: const Icon(LucideIcons.arrowLeftRight, size: 15),
              label: const Text('Movimentar'),
            ),
            IconButton(
              tooltip: 'Editar ${investment.product}',
              onPressed: () => showInvestmentForm(
                context,
                accounts: accounts,
                existing: investment,
              ),
              icon: const Icon(LucideIcons.pencil, size: 16),
            ),
          ],
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {required this.style, this.alignEnd = false});

  final String text;
  final TextStyle style;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
    child: Text(
      text,
      style: style,
      textAlign: alignEnd ? TextAlign.right : TextAlign.left,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// A caixa de escolha do objetivo na linha: troca e grava na hora.
class _GoalSelect extends ConsumerWidget {
  const _GoalSelect({required this.investment});

  final Investment investment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    return DropdownButton<InvestmentGoal>(
      value: investment.goal,
      isDense: true,
      isExpanded: true,
      underline: const SizedBox.shrink(),
      style: AppTypography.small().copyWith(color: context.colors.ink2),
      items: [
        for (final goal in InvestmentGoal.values)
          DropdownMenuItem(value: goal, child: Text(goal.label)),
      ],
      onChanged: (goal) async {
        if (goal == null || goal == investment.goal) return;
        try {
          await ref
              .read(investmentRepositoryProvider)
              .changeGoal(investment.id, goal);
        } on Object {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Não foi possível trocar o objetivo.'),
            ),
          );
        }
      },
    );
  }
}
