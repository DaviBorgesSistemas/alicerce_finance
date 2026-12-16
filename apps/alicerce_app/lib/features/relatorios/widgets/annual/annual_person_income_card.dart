import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_sizes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/app_card.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/money_text.dart';

/// "Renda por titular no ano": quanto cada titular recebeu em [AnnualReport.year]
/// e a parte dele na renda da família. A renda é a dos lançamentos de
/// categorias de entrada; lançamentos sem titular ficam numa linha à parte.
class AnnualPersonIncomeCard extends StatelessWidget {
  const AnnualPersonIncomeCard({super.key, required this.report});

  final AnnualReport report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final unassigned = report.unassignedIncome;
    return AppCard(
      title: 'Renda por titular',
      trailing: Text(
        'categorias de entrada',
        style: AppTypography.small().copyWith(color: colors.muted),
      ),
      child: report.holdersIncome.isZero
          ? Text(
              'Escolha o titular nos lançamentos de renda (ex.: salário) para '
              'ver quanto cada pessoa recebeu em ${report.year}.',
              style: AppTypography.body().copyWith(color: colors.ink2),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in report.holderIncomes)
                  _IncomeRow(
                    name: row.person.name,
                    total: row.total,
                    share: report.incomeShareOf(row.total),
                  ),
                if (unassigned != null)
                  _IncomeRow(
                    name: 'Sem titular',
                    total: unassigned,
                    share: report.incomeShareOf(unassigned),
                  ),
              ],
            ),
    );
  }
}

class _IncomeRow extends StatelessWidget {
  const _IncomeRow({
    required this.name,
    required this.total,
    required this.share,
  });

  final String name;
  final Money total;
  final double? share;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final share = this.share;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        spacing: AppSizes.gap,
        children: [
          Expanded(
            child: Text(
              name,
              style: AppTypography.body(weight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (share != null)
            Text(
              '${Formatters.percent(share)} da renda',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          MoneyText(total),
          Text(
            'no ano',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }
}
