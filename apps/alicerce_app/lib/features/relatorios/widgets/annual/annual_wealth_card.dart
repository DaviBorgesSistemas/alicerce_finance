import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/app_card.dart';
import '../report_table_parts.dart';

/// "Patrimônio e investimentos em 31/12": a posição no fim do ano ao lado
/// da do ano anterior, para preencher "Bens e direitos" e "Dívidas" da
/// declaração. Bens e dívidas só têm o total (a fotografia mensal do
/// patrimônio); os investimentos aparecem um a um.
class AnnualWealthCard extends StatelessWidget {
  const AnnualWealthCard({super.key, required this.wealth});

  final AnnualWealthReport wealth;

  static const _amountWidth = 120.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final year = wealth.year;
    final netWorth = wealth.netWorth;
    final previous = wealth.previousNetWorth;
    return AppCard(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: reportTablePadding,
            child: Text(
              'Patrimônio e investimentos em 31/12',
              style: AppTypography.cardTitle().copyWith(color: colors.ink),
            ),
          ),
          const SizedBox(height: 12),
          if (wealth.isEmpty)
            Padding(
              padding: reportTablePadding.add(
                const EdgeInsets.only(bottom: 14),
              ),
              child: Text(
                'Cadastre investimentos, bens e dívidas em Investimentos e '
                'Patrimônio. O Alicerce guarda uma fotografia do patrimônio '
                'a cada mês e, no fim do ano, ela aparece aqui.',
                style: AppTypography.body().copyWith(color: colors.ink2),
              ),
            )
          else ...[
            ReportTableHeader(
              children: [
                const Expanded(child: ReportColumnTitle('Patrimônio')),
                _title('31/12/${year - 1}'),
                _title('31/12/$year'),
              ],
            ),
            _Row(
              label: 'Ativos',
              previous: previous?.assets,
              current: netWorth?.assets,
            ),
            _Row(
              label: 'Dívidas',
              previous: previous?.debts,
              current: netWorth?.debts,
            ),
            _Row(
              label: 'Patrimônio líquido',
              previous: previous?.net,
              current: netWorth?.net,
              isBold: true,
            ),
            if (netWorth == null)
              Padding(
                padding: reportTablePadding.add(
                  const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text(
                  'Não há fotografia do patrimônio em $year.',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ),
            const SizedBox(height: 16),
            ReportTableHeader(
              children: [
                const Expanded(child: ReportColumnTitle('Investimento')),
                _title('31/12/${year - 1}'),
                _title('31/12/$year'),
              ],
            ),
            if (wealth.investments.isEmpty)
              Padding(
                padding: reportTablePadding.add(
                  const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  'Nenhum investimento com saldo registrado até 31/12/$year.',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              )
            else ...[
              for (final position in wealth.investments)
                _Row(
                  label: position.investment.product,
                  detail: position.institutionName,
                  previous: position.previousBalance,
                  current: position.balance,
                ),
              _Row(
                label: 'Total investido',
                previous: wealth.previousInvestmentsBalance,
                current: wealth.investmentsBalance,
                isBold: true,
              ),
            ],
          ],
        ],
      ),
    );
  }

  static Widget _title(String label) => SizedBox(
    width: _amountWidth,
    child: ReportColumnTitle(label, isNumeric: true),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.previous,
    required this.current,
    this.detail = '',
    this.isBold = false,
  });

  final String label;

  /// A instituição, em letra menor embaixo do nome.
  final String detail;

  /// `null` = sem dado (mostra "—").
  final Money? previous;
  final Money? current;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: reportTablePadding,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(
                    weight: isBold ? FontWeight.w700 : FontWeight.w500,
                  ).copyWith(color: colors.ink),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
              ],
            ),
          ),
          _amount(previous),
          _amount(current),
        ],
      ),
    );
  }

  Widget _amount(Money? value) => SizedBox(
    width: AnnualWealthCard._amountWidth,
    child: value == null
        ? const ReportAmount(Money.zero)
        : ReportAmount(value, isBold: isBold, isRounded: false),
  );
}
