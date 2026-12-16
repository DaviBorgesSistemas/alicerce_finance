import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_sizes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/app_card.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/hex_color.dart';
import '../report_table_parts.dart';

/// Qual lado das categorias o cartão mostra.
enum AnnualSide {
  income('Entradas por categoria'),
  expenses('Saídas por categoria');

  const AnnualSide(this.title);

  final String title;
}

/// O total de cada categoria no ano, agrupado por classificação (com o
/// subtotal dela) e com a parte de cada uma no total. Lançamentos sem
/// categoria entram numa linha à parte, para a soma bater com o resumo.
class AnnualCategoriesCard extends StatelessWidget {
  const AnnualCategoriesCard({
    super.key,
    required this.report,
    required this.side,
  });

  final AnnualReport report;
  final AnnualSide side;

  static const _amountWidth = 120.0;
  static const _shareWidth = 64.0;

  List<AnnualGroupTotal> get _groups => switch (side) {
    AnnualSide.income => report.incomeGroups,
    AnnualSide.expenses => report.expenseGroups,
  };

  Money get _uncategorized => switch (side) {
    AnnualSide.income => report.uncategorizedIncome,
    AnnualSide.expenses => report.uncategorizedExpense,
  };

  Money get _total => switch (side) {
    AnnualSide.income => report.income,
    AnnualSide.expenses => report.expense,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final groups = _groups;
    final uncategorized = _uncategorized;
    return AppCard(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: reportTablePadding,
            child: Text(
              side.title,
              style: AppTypography.cardTitle().copyWith(color: colors.ink),
            ),
          ),
          const SizedBox(height: 12),
          if (groups.isEmpty && uncategorized.isZero)
            Padding(
              padding: reportTablePadding.add(
                const EdgeInsets.only(bottom: 14),
              ),
              child: Text(
                'Nenhum lançamento nesta lista em ${report.year}.',
                style: AppTypography.body().copyWith(color: colors.ink2),
              ),
            )
          else ...[
            const ReportTableHeader(
              children: [
                Expanded(child: ReportColumnTitle('Classificação e categoria')),
                SizedBox(
                  width: _amountWidth,
                  child: ReportColumnTitle('Total no ano', isNumeric: true),
                ),
                SizedBox(
                  width: _shareWidth,
                  child: ReportColumnTitle('% do total', isNumeric: true),
                ),
              ],
            ),
            for (final group in groups) ...[
              _Row(
                label: group.group.name,
                amount: group.total,
                share: _shareOf(group.total),
                color: colorFromHex(group.group.colorHex),
                isGroup: true,
              ),
              for (final category in group.categories)
                _Row(
                  label: category.category.name,
                  amount: category.total,
                  share: _shareOf(category.total),
                ),
            ],
            if (!uncategorized.isZero)
              _Row(
                label: 'Sem categoria',
                amount: uncategorized,
                share: _shareOf(uncategorized),
                isGroup: true,
              ),
          ],
        ],
      ),
    );
  }

  double? _shareOf(Money amount) =>
      _total.isPositive ? amount.cents / _total.cents : null;
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.amount,
    required this.share,
    this.color,
    this.isGroup = false,
  });

  final String label;
  final Money amount;
  final double? share;
  final Color? color;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final share = this.share;
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: reportTablePadding,
      decoration: BoxDecoration(
        color: isGroup ? colors.surface2 : null,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: isGroup ? 0 : AppSizes.gap * 2),
              child: Row(
                spacing: 8,
                children: [
                  if (color != null)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const SizedBox(width: 10, height: 10),
                    ),
                  Expanded(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(
                        weight: isGroup ? FontWeight.w700 : FontWeight.w500,
                      ).copyWith(color: colors.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: AnnualCategoriesCard._amountWidth,
            child: ReportAmount(amount, isBold: isGroup, isRounded: false),
          ),
          SizedBox(
            width: AnnualCategoriesCard._shareWidth,
            child: Text(
              share == null ? '—' : Formatters.percent(share),
              textAlign: TextAlign.end,
              style: AppTypography.number(
                size: 13,
              ).copyWith(color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
