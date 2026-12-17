import 'dart:math';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_sizes.dart';
import '../contas/contas_providers.dart';
import 'lancamentos_controller.dart';
import 'lancamentos_providers.dart';
import 'widgets/expected_transactions_card.dart';
import 'widgets/month_goal_summary_card.dart';
import 'widgets/month_kpis.dart';
import 'widgets/transaction_table_layout.dart';
import 'widgets/transactions_card.dart';
import '../../app/theme/screen_size.dart';

/// Lançamentos: "para onde foi o dinheiro?". Indicadores do mês no topo,
/// a tabela do mês com filtros, ordem e seleção em massa e, embaixo, os
/// previstos do mês que ainda não foram lançados.
class LancamentosPage extends ConsumerWidget {
  const LancamentosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(
      lancamentosControllerProvider.select((view) => view.month),
    );
    final listing = ref.watch(transactionListingProvider).value;
    final accounts = ref.watch(accountsProvider).value;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = min(
          constraints.maxWidth - 2 * context.pagePadding,
          AppSizes.contentMaxWidth,
        );
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                context.pagePadding,
                4,
                context.pagePadding,
                48,
              ),
              sliver: SliverConstrainedCrossAxis(
                maxExtent: AppSizes.contentMaxWidth,
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: MonthKpis(
                        month: month,
                        summary: listing?.summary,
                        previousSummary: listing?.previousSummary,
                        accountsBalance: accounts == null
                            ? null
                            : Money.sum(
                                accounts.map((account) => account.balance),
                              ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 18)),
                    TransactionsCard(
                      layout: TransactionTableLayout.forWidth(contentWidth),
                    ),
                    const SliverToBoxAdapter(child: ExpectedTransactionsCard()),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: MonthGoalSummaryCard(month: month),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
