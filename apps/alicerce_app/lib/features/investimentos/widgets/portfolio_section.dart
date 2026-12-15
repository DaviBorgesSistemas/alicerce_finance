import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/section_header.dart';
import '../../../ui/skeleton_lines.dart';
import '../../contas/contas_providers.dart';
import '../investimentos_providers.dart';
import 'investment_form.dart';
import 'investments_table.dart';
import 'portfolio_summary.dart';

enum _PortfolioView { table, summary }

/// A carteira: cabeçalho com a escolha Tabela ou Resumo e "Novo ativo", e
/// embaixo a tabela ou as roscas.
class PortfolioSection extends ConsumerStatefulWidget {
  const PortfolioSection({super.key});

  @override
  ConsumerState<PortfolioSection> createState() => _PortfolioSectionState();
}

class _PortfolioSectionState extends ConsumerState<PortfolioSection> {
  _PortfolioView _view = _PortfolioView.table;

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final accounts = ref.watch(accountsProvider);
    final loadedAccounts = accounts.value;

    void openNewInvestmentForm() =>
        showInvestmentForm(context, accounts: loadedAccounts ?? const []);

    final Widget content;
    if (portfolio.hasError || accounts.hasError) {
      content = _card(
        LoadError(
          message: 'Não foi possível carregar a carteira.',
          onRetry: () {
            ref.invalidate(investmentsProvider);
            ref.invalidate(accountsProvider);
          },
        ),
      );
    } else if (portfolio.value case final loaded? when loadedAccounts != null) {
      content = loaded.isEmpty
          ? _card(
              EmptyState(
                icon: LucideIcons.chartColumn,
                message:
                    'Nenhum ativo na carteira.\nCadastre os investimentos da '
                    'família para acompanhar saldos e objetivos.',
                action: FilledButton.icon(
                  onPressed: openNewInvestmentForm,
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Cadastrar ativo'),
                ),
              ),
            )
          : _loaded(loaded, loadedAccounts);
    } else {
      content = _card(const SkeletonLines());
    }

    final hasAssets = portfolio.value?.isEmpty == false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Carteira',
          actions: [
            if (hasAssets)
              SegmentedButton<_PortfolioView>(
                segments: const [
                  ButtonSegment(
                    value: _PortfolioView.table,
                    label: Text('Tabela'),
                  ),
                  ButtonSegment(
                    value: _PortfolioView.summary,
                    label: Text('Resumo'),
                  ),
                ],
                selected: {_view},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    setState(() => _view = selection.single),
              ),
            FilledButton.icon(
              onPressed: loadedAccounts == null ? null : openNewInvestmentForm,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Novo ativo'),
            ),
          ],
        ),
        content,
      ],
    );
  }

  static Widget _card(Widget child) =>
      AppCard(padding: EdgeInsets.zero, child: child);

  Widget _loaded(InvestmentPortfolio portfolio, List<Account> accounts) =>
      switch (_view) {
        _PortfolioView.table => _card(
          InvestmentsTable(portfolio: portfolio, accounts: accounts),
        ),
        _PortfolioView.summary =>
          portfolio.total.isPositive
              ? PortfolioSummary(portfolio: portfolio)
              : const AppCard(
                  child: EmptyState(
                    icon: LucideIcons.chartPie,
                    message:
                        'Todos os saldos estão zerados.\nInforme o saldo dos '
                        'ativos para ver a composição.',
                  ),
                ),
      };
}
