import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/sparkline.dart';
import '../../categorias/categories_provider.dart';
import 'report_table_parts.dart';

/// Larguras das colunas da tendência. Com muitos meses, a tabela passa da
/// largura do cartão e rola para o lado; a coluna da categoria fica com o
/// que sobrar, nunca menos que [categoryMinWidth].
abstract final class _Columns {
  static const bubble = 44.0;
  static const categoryMinWidth = 170.0;
  static const month = 72.0;
  static const sparkline = 104.0;
  static const average = 92.0;
  static const share = 84.0;
  static const change = 100.0;

  static double minimumWidth(int monthCount) =>
      reportTablePadding.horizontal +
      bubble +
      categoryMinWidth +
      month * monthCount +
      sparkline +
      average +
      share +
      change;
}

/// A tabela da tendência por categoria: uma linha por categoria com o valor
/// de cada mês, o minigráfico, a média, a parte no total e a variação do
/// último mês fechado; no rodapé, o total de cada mês. Clicar numa linha
/// abre os lançamentos da categoria.
class CategoryTrendTable extends StatelessWidget {
  const CategoryTrendTable({
    super.key,
    required this.trend,
    required this.onCategoryTap,
  });

  final CategoryTrendReport trend;
  final ValueChanged<CategoryTrend> onCategoryTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.max(
        constraints.maxWidth,
        _Columns.minimumWidth(trend.months.length),
      );
      final table = SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderRow(months: trend.months),
            for (final row in trend.rows)
              _CategoryRow(
                row: row,
                side: trend.side,
                onTap: () => onCategoryTap(row),
              ),
            _TotalRow(trend: trend),
          ],
        ),
      );
      if (width <= constraints.maxWidth) return table;
      return _HorizontalScroll(child: table);
    },
  );
}

/// Rolagem para o lado com a barra sempre visível, para quem usa o mouse
/// perceber que há mais meses fora da vista.
class _HorizontalScroll extends StatefulWidget {
  const _HorizontalScroll({required this.child});

  final Widget child;

  @override
  State<_HorizontalScroll> createState() => _HorizontalScrollState();
}

class _HorizontalScrollState extends State<_HorizontalScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    thumbVisibility: true,
    child: SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 12),
      child: widget.child,
    ),
  );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.months});

  final List<Month> months;

  @override
  Widget build(BuildContext context) => ReportTableHeader(
    children: [
      const SizedBox(width: _Columns.bubble),
      const Expanded(child: ReportColumnTitle('Categoria')),
      for (final (index, month) in months.indexed)
        SizedBox(
          width: _Columns.month,
          child: ReportColumnTitle(
            Formatters.monthShort(month),
            isNumeric: true,
            tooltip: index == months.length - 1
                ? 'Mês em andamento: não entra na média'
                : null,
          ),
        ),
      const SizedBox(
        width: _Columns.sparkline,
        child: Padding(
          padding: EdgeInsets.only(left: 14),
          child: ReportColumnTitle('Tendência'),
        ),
      ),
      const SizedBox(
        width: _Columns.average,
        child: ReportColumnTitle(
          'Média',
          isNumeric: true,
          tooltip: 'Média dos meses fechados',
        ),
      ),
      const SizedBox(
        width: _Columns.share,
        child: ReportColumnTitle(
          '% do total',
          isNumeric: true,
          tooltip: 'Parte da categoria no total dos meses fechados',
        ),
      ),
      const SizedBox(
        width: _Columns.change,
        child: ReportColumnTitle(
          'Últ. fechado',
          isNumeric: true,
          tooltip:
              'Último mês fechado comparado à média dos meses fechados '
              'anteriores',
        ),
      ),
    ],
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.row,
    required this.side,
    required this.onTap,
  });

  final CategoryTrend row;
  final TrendSide side;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = row.category;
    final average = row.average;
    return Semantics(
      button: true,
      hint: 'Ver os lançamentos da categoria',
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: reportTablePadding,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.line)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: _Columns.bubble,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CategoryBubble(
                    category: categoryOptionOf(category),
                    size: 30,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      category.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(
                        weight: FontWeight.w600,
                      ).copyWith(color: colors.ink),
                    ),
                    Text(
                      category.group.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.small().copyWith(
                        color: colors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              for (final amount in row.amounts)
                SizedBox(
                  width: _Columns.month,
                  child: ReportAmount(amount, showsSymbol: false),
                ),
              SizedBox(
                width: _Columns.sparkline,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Sparkline(
                    values: row.amounts,
                    color: colorFromHex(category.group.colorHex),
                  ),
                ),
              ),
              SizedBox(
                width: _Columns.average,
                child: average == null
                    ? const _Dash(meaning: 'sem média ainda')
                    : ReportAmount(average),
              ),
              SizedBox(
                width: _Columns.share,
                child: Text(
                  Formatters.percent(row.share),
                  textAlign: TextAlign.end,
                  style: AppTypography.number(
                    size: 13,
                  ).copyWith(color: colors.ink2),
                ),
              ),
              SizedBox(
                width: _Columns.change,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _ChangeBadge(change: row.change, side: side),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A variação com seta e sinal; a cor diz se é bom ou ruim (alta nas
/// saídas é ruim, nas entradas é boa), mas nunca vai sozinha.
class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.change, required this.side});

  final double? change;
  final TrendSide side;

  /// Acima disso, mostra "+999%" (uma categoria que quase não tinha gasto).
  static const _maxShownChange = 9.99;

  @override
  Widget build(BuildContext context) {
    final change = this.change;
    if (change == null) return const _Dash(meaning: 'sem comparação');
    final colors = context.colors;
    final text = Formatters.signedPercent(math.min(change, _maxShownChange));
    if (text == Formatters.percent(0)) {
      return Text(
        text,
        semanticsLabel: '$text, igual à média dos meses anteriores',
        style: AppTypography.number(size: 13).copyWith(color: colors.muted),
      );
    }
    final isIncrease = change > 0;
    final isGood = isIncrease == (side == TrendSide.income);
    final color = isGood ? colors.positive : colors.negative;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(
          isIncrease ? LucideIcons.trendingUp : LucideIcons.trendingDown,
          size: 15,
          color: color,
        ),
        Text(
          text,
          semanticsLabel: isIncrease
              ? '$text, alta no último mês fechado'
              : '$text, queda no último mês fechado',
          style: AppTypography.number(
            size: 13,
            weight: FontWeight.w700,
          ).copyWith(color: color),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.trend});

  final CategoryTrendReport trend;

  @override
  Widget build(BuildContext context) {
    final averageTotal = trend.averageTotal;
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: reportTablePadding,
      child: Row(
        children: [
          const SizedBox(width: _Columns.bubble),
          Expanded(
            child: Text(
              'Total',
              style: AppTypography.body(
                weight: FontWeight.w700,
              ).copyWith(color: context.colors.ink),
            ),
          ),
          for (final amount in trend.monthTotals)
            SizedBox(
              width: _Columns.month,
              child: ReportAmount(amount, showsSymbol: false, isBold: true),
            ),
          const SizedBox(width: _Columns.sparkline),
          SizedBox(
            width: _Columns.average,
            child: averageTotal == null
                ? const _Dash(meaning: 'sem média ainda')
                : ReportAmount(averageTotal, isBold: true),
          ),
          const SizedBox(width: _Columns.share + _Columns.change),
        ],
      ),
    );
  }
}

/// "—" na tabela; [meaning] é o que o leitor de tela diz no lugar.
class _Dash extends StatelessWidget {
  const _Dash({required this.meaning});

  final String meaning;

  @override
  Widget build(BuildContext context) => Text(
    '—',
    textAlign: TextAlign.end,
    semanticsLabel: meaning,
    style: AppTypography.number(size: 13).copyWith(color: context.colors.faint),
  );
}
