import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import 'report_table_parts.dart';
import '../../../ui/scroll_if_narrow.dart';

/// Os números do fluxo de caixa em tabela, do mês mais recente para o mais
/// antigo: entradas, saídas, resultado e quanto das entradas sobrou.
/// Clicar num mês abre os lançamentos dele. É também a forma acessível do
/// gráfico.
class CashFlowTableCard extends StatelessWidget {
  const CashFlowTableCard({
    super.key,
    required this.report,
    required this.onMonthTap,
  });

  final CashFlowReport report;
  final ValueChanged<Month> onMonthTap;

  static const _amountWidth = 80.0;
  static const _savingsWidth = 76.0;

  /// Espaço do mês com "em andamento" embaixo.
  static const _monthMinWidth = 84.0;

  /// Abaixo desta largura a tabela não cabe: quem a coloca ao lado do
  /// gráfico precisa passar para um embaixo do outro.
  static double get minimumWidth =>
      reportTablePadding.horizontal +
      _monthMinWidth +
      3 * _amountWidth +
      _savingsWidth;

  /// Abaixo desta largura a tabela desliza para os lados (celular).
  static const _minTableWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    final firstMonth = report.months.first.month;
    return AppCard(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: ScrollIfNarrow(
        minWidth: _minTableWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                SizedBox(
                  width: _savingsWidth,
                  child: ReportColumnTitle(
                    'Poupança',
                    isNumeric: true,
                    tooltip: 'Parte das entradas que sobrou no mês',
                  ),
                ),
              ],
            ),
            for (final month in report.months.reversed)
              _MonthRow(month: month, onTap: () => onMonthTap(month.month)),
            if (report.startsAfterPeriodStart)
              Padding(
                padding: reportTablePadding.add(
                  const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text(
                  'Sem lançamentos antes de ${Formatters.month(firstMonth)}.',
                  style: AppTypography.small().copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({required this.month, required this.onTap});

  final CashFlowMonth month;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final savingsRate = month.savingsRate;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Formatters.monthShort(month.month),
                      semanticsLabel: monthName,
                      style: AppTypography.body(
                        weight: FontWeight.w600,
                      ).copyWith(color: colors.ink),
                    ),
                    if (month.isInProgress)
                      Text(
                        'em andamento',
                        style: AppTypography.small().copyWith(
                          color: colors.muted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: CashFlowTableCard._amountWidth,
                child: ReportAmount(month.income),
              ),
              SizedBox(
                width: CashFlowTableCard._amountWidth,
                child: ReportAmount(month.expense),
              ),
              SizedBox(
                width: CashFlowTableCard._amountWidth,
                child: ReportAmount(month.net, isSigned: true),
              ),
              SizedBox(
                width: CashFlowTableCard._savingsWidth,
                child: Text(
                  savingsRate == null
                      ? '—'
                      : Formatters.percent(savingsRate).replaceFirst('-', '−'),
                  textAlign: TextAlign.end,
                  style: AppTypography.number(size: 13).copyWith(
                    color: savingsRate == null ? colors.muted : colors.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
