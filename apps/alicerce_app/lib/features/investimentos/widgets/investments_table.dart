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
import '../../../ui/empty_state.dart';
import '../portfolio_view_controller.dart';
import 'investment_form.dart';
import 'movement_form.dart';
import 'portfolio_toolbar.dart';

/// A carteira em tabela (INV-08): produto, classe, categoria, liquidez,
/// instituição, saldo, parte da carteira e objetivo, que se troca na própria
/// linha. Em cima, busca e filtros; o título de cada coluna ordena; a caixa de
/// cada linha seleciona e a faixa de seleção soma o que foi marcado (INV-11).
/// Em janelas estreitas a tabela rola para o lado.
class InvestmentsTable extends ConsumerWidget {
  const InvestmentsTable({
    super.key,
    required this.portfolio,
    required this.accounts,
  });

  final InvestmentPortfolio portfolio;
  final List<Account> accounts;

  static const _columnWidths = <int, TableColumnWidth>{
    0: FixedColumnWidth(44),
    1: FixedColumnWidth(190),
    2: FixedColumnWidth(110),
    3: FixedColumnWidth(120),
    4: FixedColumnWidth(110),
    5: FixedColumnWidth(150),
    6: FixedColumnWidth(120),
    7: FixedColumnWidth(90),
    8: FixedColumnWidth(220),
    9: FixedColumnWidth(250),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(portfolioQueryProvider);
    final accountsById = {for (final account in accounts) account.id: account};
    final visible = query.apply(
      portfolio.investments,
      institutionNameOf: (accountId) =>
          accountsById[accountId]?.institution ?? '',
    );
    final selectedIds = ref.watch(selectedInvestmentIdsProvider);
    final selected = [
      for (final investment in visible)
        if (selectedIds.contains(investment.id)) investment,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PortfolioToolbar(),
        if (selected.isNotEmpty)
          _SelectionBar(selected: selected, portfolioTotal: portfolio.total),
        if (visible.isEmpty)
          _NoResult(query: query)
        else
          _scrollableTable(
            context,
            ref,
            query,
            visible,
            selected,
            accountsById,
          ),
      ],
    );
  }

  Widget _scrollableTable(
    BuildContext context,
    WidgetRef ref,
    PortfolioQuery query,
    List<Investment> visible,
    List<Investment> selected,
    Map<String, Account> accountsById,
  ) {
    final colors = context.colors;
    final header = AppTypography.small(
      weight: FontWeight.w700,
    ).copyWith(color: colors.muted);
    final selectedIds = {for (final investment in selected) investment.id};
    final allSelected = selected.length == visible.length;
    final selection = ref.read(selectedInvestmentIdsProvider.notifier);
    Widget sortHeader(String label, PortfolioSortColumn column) => _SortHeader(
      label: label,
      style: header,
      query: query,
      column: column,
      alignEnd: column == PortfolioSortColumn.balance,
    );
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
                  Checkbox(
                    value: allSelected,
                    semanticLabel: 'Selecionar todos os ativos exibidos',
                    onChanged: (isChecked) => isChecked == true
                        ? selection.selectAll(
                            visible.map((investment) => investment.id),
                          )
                        : selection.clear(),
                  ),
                  sortHeader('Produto', PortfolioSortColumn.product),
                  sortHeader('Classe', PortfolioSortColumn.assetClass),
                  sortHeader('Categoria', PortfolioSortColumn.category),
                  sortHeader('Liquidez', PortfolioSortColumn.liquidity),
                  sortHeader('Instituição', PortfolioSortColumn.institution),
                  sortHeader('Saldo', PortfolioSortColumn.balance),
                  _Cell('% da carteira', style: header, alignEnd: true),
                  _Cell('Objetivo', style: header),
                  const SizedBox.shrink(),
                ],
              ),
              for (final investment in visible)
                _row(
                  context,
                  ref,
                  investment,
                  accountsById,
                  isSelected: selectedIds.contains(investment.id),
                ),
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
    Map<String, Account> accountsById, {
    required bool isSelected,
  }) {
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
        Checkbox(
          value: isSelected,
          semanticLabel: 'Selecionar ${investment.product}',
          onChanged: (_) => ref
              .read(selectedInvestmentIdsProvider.notifier)
              .toggle(investment.id),
        ),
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

/// O título de uma coluna que ordena a tabela ao ser clicado, com a seta do
/// sentido atual.
class _SortHeader extends ConsumerWidget {
  const _SortHeader({
    required this.label,
    required this.style,
    required this.query,
    required this.column,
    required this.alignEnd,
  });

  final String label;
  final TextStyle style;
  final PortfolioQuery query;
  final PortfolioSortColumn column;
  final bool alignEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSorting = query.sortColumn == column;
    return Tooltip(
      message: 'Ordenar por $label',
      child: InkWell(
        onTap: () => ref.read(portfolioQueryProvider.notifier).sortBy(column),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            mainAxisAlignment: alignEnd
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSorting)
                Icon(
                  query.isAscending
                      ? LucideIcons.arrowUp
                      : LucideIcons.arrowDown,
                  size: 14,
                  color: style.color,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "2 selecionados · R$ 17.000,00 · 85% da carteira", com "Limpar seleção".
class _SelectionBar extends ConsumerWidget {
  const _SelectionBar({required this.selected, required this.portfolioTotal});

  final List<Investment> selected;
  final Money portfolioTotal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final sum = Money.sum(selected.map((investment) => investment.balance));
    final share = portfolioTotal.isPositive
        ? sum.cents / portfolioTotal.cents
        : 0.0;
    final summary =
        '${Formatters.count(selected.length, 'selecionado', 'selecionados')} · '
        '${Formatters.money(sum)} · '
        '${Formatters.percent(share)} da carteira';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.limeSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                summary,
                style: AppTypography.small(
                  weight: FontWeight.w700,
                ).copyWith(color: colors.forest),
              ),
            ),
          ),
          TextButton(
            onPressed: ref.read(selectedInvestmentIdsProvider.notifier).clear,
            child: const Text('Limpar seleção'),
          ),
        ],
      ),
    );
  }
}

/// A busca ou os filtros não acharam nada.
class _NoResult extends ConsumerWidget {
  const _NoResult({required this.query});

  final PortfolioQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) => EmptyState(
    icon: LucideIcons.searchX,
    message: 'Nenhum ativo combina com a busca e os filtros.',
    action: query.hasFilter
        ? OutlinedButton(
            onPressed: ref.read(portfolioQueryProvider.notifier).clearFilters,
            child: const Text('Limpar filtros'),
          )
        : null,
  );
}
