import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/app_card.dart';
import '../../../../ui/format/formatters.dart';
import '../report_table_parts.dart';

/// "Mês a mês": entradas, saídas e resultado de cada mês do ano, de janeiro
/// a dezembro, com o total do ano no rodapé. Clicar num mês abre os
/// lançamentos dele.
class AnnualMonthsCard extends StatelessWidget {
  const AnnualMonthsCard({
    super.key,
    required this.report,
    required this.onMonthTap,
  });

  final AnnualReport report;
  final ValueChanged<Month> onMonthTap;

  static const _amountWidth = 110.0;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: reportTablePadding,
          child: Text(
            'Mês a mês',
            style: AppTypography.cardTitle().copyWith(
              color: context.colors.ink,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const ReportTableHeader(
          children: [
            Expanded(child: ReportColumnTitle('Mês')),
            SizedBox(
              width: _amountWidth,
              child: ReportColumnTitle('Entradas', isNumeric: true),
            ),
            SizedBox(
              width: _amountWidth,
              child: ReportColumnTitle('Saídas', isNumeric: true),
            ),
            SizedBox(
              width: _amountWidth,
              child: ReportColumnTitle('Resultado', isNumeric: true),
            ),
          ],
        ),
        for (final month in report.months)
          _MonthRow(month: month, onTap: () => onMonthTap(month.month)),
        _TotalRow(report: report),
      ],
    ),
  );
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({required this.month, required this.onTap});

  final CashFlowMonth month;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final monthName = Formatters.month(month.month);
    return Semantics(
      button: true,
      label: 'Ver os lançamentos de $monthName',
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: reportTablePadding,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  Formatters.monthName(month.month),
                  semanticsLabel: monthName,
                  style: AppTypography.body(
                    weight: FontWeight.w600,
                  ).copyWith(color: colors.ink),
                ),
              ),
              if (month.isInProgress)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'em andamento',
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
                ),
              _amount(month.income),
              _amount(month.expense),
              _amount(month.net, isSigned: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.report});

  final AnnualReport report;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 48),
    padding: reportTablePadding,
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Total de ${report.year}',
            style: AppTypography.body(
              weight: FontWeight.w700,
            ).copyWith(color: context.colors.ink),
          ),
        ),
        _amount(report.income, isBold: true),
        _amount(report.expense, isBold: true),
        _amount(report.net, isSigned: true, isBold: true),
      ],
    ),
  );
}

Widget _amount(Money value, {bool isSigned = false, bool isBold = false}) =>
    SizedBox(
      width: AnnualMonthsCard._amountWidth,
      child: ReportAmount(
        value,
        isSigned: isSigned,
        isBold: isBold,
        isRounded: false,
      ),
    );
