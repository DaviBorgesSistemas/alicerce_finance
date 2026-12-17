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
import '../../familia/family_providers.dart';
import '../relatorios_controller.dart';
import '../relatorios_providers.dart';
import '../../../app/theme/screen_size.dart';

/// "Renda por pessoa": quanto cada titular traz por mês (a "Renda 1" e a
/// "Renda 2" da planilha), pela média dos meses fechados do período.
class PersonIncomeCard extends ConsumerWidget {
  const PersonIncomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(
      relatoriosControllerProvider.select((view) => view.range),
    );
    final report = ref.watch(personIncomeReportProvider(range));
    final colors = context.colors;
    return AppCard(
      title: 'Renda por pessoa',
      trailing: Text(
        'média dos meses fechados',
        style: AppTypography.small().copyWith(color: colors.muted),
      ),
      child: switch (report) {
        AsyncValue(hasError: true) => LoadError(
          message: 'Não foi possível carregar a renda por pessoa.',
          onRetry: () => retryReports(ref),
        ),
        AsyncData(:final value) when value.hasNoIncome => Text(
          'Escolha o titular nos lançamentos de renda (ex.: salário) para ver '
          'quanto cada pessoa traz por mês.',
          style: AppTypography.body().copyWith(color: colors.ink2),
        ),
        AsyncData(:final value) => _IncomeRows(report: value),
        _ => const SkeletonLines(count: 2, lineHeight: 36),
      },
    );
  }
}

class _IncomeRows extends StatelessWidget {
  const _IncomeRows({required this.report});

  final PersonIncomeReport report;

  @override
  Widget build(BuildContext context) {
    final unassigned = report.unassigned;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in report.holders)
          _IncomeRow(
            name: row.person!.name,
            row: row,
            share: report.shareOf(row),
          ),
        if (unassigned != null)
          _IncomeRow(
            name: 'Sem titular',
            row: unassigned,
            share: report.shareOf(unassigned),
          ),
      ],
    );
  }
}

class _IncomeRow extends StatelessWidget {
  const _IncomeRow({
    required this.name,
    required this.row,
    required this.share,
  });

  final String name;
  final PersonAverageIncome row;
  final double? share;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final share = this.share;
    final isMobile = context.screenSize.isMobile;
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
          if (share != null && !isMobile)
            Text(
              '${Formatters.percent(share)} da renda',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
          // No celular a parte da renda desce para baixo do valor.
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSizes.gap,
                children: [
                  MoneyText(row.average),
                  Text(
                    'por mês',
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
                ],
              ),
              if (share != null && isMobile)
                Text(
                  '${Formatters.percent(share)} da renda',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
