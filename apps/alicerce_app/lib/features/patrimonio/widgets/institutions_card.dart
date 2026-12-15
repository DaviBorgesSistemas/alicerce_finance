import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/bank_badge.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/link_button.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../../contas/contas_providers.dart';
import '../../investimentos/investimentos_providers.dart';
import '../institution_holdings.dart';

/// "Investimentos por instituição" (PAT-01): onde está o dinheiro
/// investido, com o total embaixo.
class InstitutionsCard extends ConsumerWidget {
  const InstitutionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final investments = ref.watch(investmentsProvider);
    final Widget content;
    if (accounts.hasError || investments.hasError) {
      content = LoadError(
        message: 'Não foi possível carregar os investimentos.',
        onRetry: () {
          ref.invalidate(accountsProvider);
          ref.invalidate(investmentsProvider);
        },
      );
    } else if (accounts.value case final loadedAccounts?
        when investments.value != null) {
      final holdings = holdingsByInstitution(
        accounts: loadedAccounts,
        investments: investments.requireValue,
      );
      content = holdings.isEmpty
          ? const EmptyState(
              icon: LucideIcons.chartColumn,
              message:
                  'Nenhum investimento cadastrado.\nCadastre os ativos em '
                  'Investimentos para ver onde está o dinheiro guardado.',
            )
          : _HoldingList(holdings: holdings);
    } else {
      content = const SkeletonLines();
    }
    return AppCard(
      title: 'Investimentos por instituição',
      trailing: LinkButton(
        label: 'Ver carteira',
        onPressed: () =>
            GoRouter.of(context).go(Destination.investimentos.path),
      ),
      child: content,
    );
  }
}

class _HoldingList extends StatelessWidget {
  const _HoldingList({required this.holdings});

  final List<InstitutionHolding> holdings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = Money.sum(holdings.map((holding) => holding.total));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final holding in holdings)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              spacing: 12,
              children: [
                BankBadge(
                  colorHex: holding.account.colorHex,
                  initials: holding.account.initials,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        holding.account.displayName,
                        style: AppTypography.body(weight: FontWeight.w600),
                      ),
                      Text(
                        'Atualizado em ${Formatters.date(holding.updatedAt)}',
                        style: AppTypography.small().copyWith(
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                MoneyText(holding.total, size: 15),
              ],
            ),
          ),
        Divider(color: colors.line),
        Row(
          children: [
            Expanded(
              child: Text(
                'Total',
                style: AppTypography.body().copyWith(color: colors.muted),
              ),
            ),
            MoneyText(total, size: 17),
          ],
        ),
      ],
    );
  }
}
