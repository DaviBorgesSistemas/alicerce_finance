import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/kpi_tile.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../patrimonio_providers.dart';

/// Os quatro cartões da coluna lateral (PAT-05): ativos, financiamentos,
/// empréstimos e dívidas, e o patrimônio líquido em destaque.
class NetWorthSideCards extends ConsumerWidget {
  const NetWorthSideCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netWorth = ref.watch(netWorthProvider);
    if (netWorth.hasError) {
      return AppCard(
        child: LoadError(
          message: 'Não foi possível calcular o patrimônio.',
          onRetry: () => ref.invalidate(netWorthProvider),
        ),
      );
    }
    final value = netWorth.value;
    if (value == null) {
      return const AppCard(child: SkeletonLines(count: 4));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.gridGap,
      children: [
        _NetWorthTile(netWorth: value),
        KpiTile(
          label: 'Ativos',
          icon: LucideIcons.chartColumn,
          value: MoneyText(value.assets, size: 25),
          caption: Text(
            'Investimentos ${Formatters.money(value.investments)} · contas '
            '${Formatters.money(value.accountsBalance)} · bens '
            '${Formatters.money(value.possessionsTotal)}',
            style: AppTypography.small().copyWith(color: context.colors.muted),
          ),
        ),
        KpiTile(
          label: 'Financiamentos',
          icon: LucideIcons.car,
          value: MoneyText(value.financingBalance, size: 25),
          caption: const _Caption('Saldo devedor dos financiamentos'),
        ),
        KpiTile(
          label: 'Empréstimos e dívidas',
          icon: LucideIcons.receipt,
          value: MoneyText(value.loanBalance, size: 25),
          caption: const _Caption('Saldo devedor de empréstimos e dívidas'),
        ),
      ],
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.small().copyWith(color: context.colors.muted),
  );
}

/// O patrimônio líquido, em destaque: negativo aparece com sinal, cor e a
/// frase "Deve mais do que tem", nunca só em vermelho.
class _NetWorthTile extends StatelessWidget {
  const _NetWorthTile({required this.netWorth});

  final NetWorth netWorth;

  @override
  Widget build(BuildContext context) {
    final isNegative = netWorth.value.isNegative;
    return KpiTile(
      label: 'Patrimônio líquido',
      icon: LucideIcons.landmark,
      value: MoneyText(netWorth.value, size: 28, tone: MoneyTone.signed),
      caption: Row(
        spacing: 6,
        children: [
          if (isNegative)
            Icon(
              LucideIcons.triangleAlert,
              size: 14,
              color: context.colors.negative,
            ),
          Flexible(
            child: _Caption(
              isNegative
                  ? 'Deve mais do que tem: ativos menos dívidas'
                  : 'Ativos menos dívidas',
            ),
          ),
        ],
      ),
    );
  }
}
