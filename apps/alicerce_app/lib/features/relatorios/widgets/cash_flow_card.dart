import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../report_texts.dart';
import 'cash_flow_chart.dart';

/// "Fluxo de caixa": o gráfico de entradas, saídas e resultado por mês, a
/// legenda e o resumo em texto (também para leitores de tela).
class CashFlowCard extends StatelessWidget {
  const CashFlowCard({super.key, required this.report});

  final CashFlowReport report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final summary = ReportTexts.cashFlowSummary(report);
    final note = AppTypography.small().copyWith(color: colors.muted);
    return AppCard(
      title: 'Fluxo de caixa',
      trailing: Text('Classificação neutra não entra', style: note),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Semantics(
            label: summary,
            container: true,
            child: CashFlowChart(months: report.months),
          ),
          const _Legend(),
          ExcludeSemantics(
            child: Text(
              '$summary ${_inProgressNote(report)}',
              style: AppTypography.small().copyWith(color: colors.ink2),
            ),
          ),
        ],
      ),
    );
  }

  static String _inProgressNote(CashFlowReport report) =>
      '${Formatters.monthTitle(report.period.currentMonth)} ainda está em '
      'andamento e não entra nas médias.';
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [
          _LegendItem(
            name: 'Entradas',
            mark: _Swatch(color: colors.positive),
          ),
          _LegendItem(
            name: 'Saídas',
            mark: _Swatch(color: colors.orange),
          ),
          _LegendItem(
            name: 'Resultado do mês',
            mark: _LineMark(color: colors.forest, fill: colors.surface),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.name, required this.mark});

  final String name;
  final Widget mark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 7,
    children: [
      mark,
      Text(
        name,
        style: AppTypography.small().copyWith(color: context.colors.ink2),
      ),
    ],
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// Traço com o marcador redondo, como a linha do gráfico.
class _LineMark extends StatelessWidget {
  const _LineMark({required this.color, required this.fill});

  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 22,
    height: 10,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(height: 2, color: color),
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
        ),
      ],
    ),
  );
}
