import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../relatorios_providers.dart';

/// "Gastos por tag": quanto cada assunto (Férias, Reembolso) movimentou no
/// período, da tag com mais saídas para a com menos.
class TagSpendingCard extends ConsumerWidget {
  const TagSpendingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(tagTotalsProvider);
    final colors = context.colors;
    return AppCard(
      title: 'Gastos por tag',
      trailing: Text(
        'no período',
        style: AppTypography.small().copyWith(color: colors.muted),
      ),
      child: switch (tags) {
        AsyncValue(hasError: true) => LoadError(
          message: 'Não foi possível carregar os gastos por tag.',
          onRetry: () => retryReports(ref),
        ),
        AsyncData(:final value) when value.isEmpty => Text(
          'Use tags nos lançamentos (ex.: Férias, Reembolso) para ver quanto '
          'cada assunto custou.',
          style: AppTypography.body().copyWith(color: colors.ink2),
        ),
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final tag in value) _TagRow(tag: tag)],
        ),
        _ => const SkeletonLines(count: 2, lineHeight: 36),
      },
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({required this.tag});

  final TagTotal tag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        spacing: AppSizes.gap,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              tag.name,
              style: AppTypography.small(
                weight: FontWeight.w700,
              ).copyWith(color: colors.forest2),
            ),
          ),
          Expanded(
            child: Text(
              Formatters.count(
                tag.transactionCount,
                'lançamento',
                'lançamentos',
              ),
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          ),
          if (tag.income.isPositive)
            MoneyText(tag.income, tone: MoneyTone.signed),
          if (tag.expense.isPositive)
            MoneyText(-tag.expense, tone: MoneyTone.signed),
        ],
      ),
    );
  }
}
