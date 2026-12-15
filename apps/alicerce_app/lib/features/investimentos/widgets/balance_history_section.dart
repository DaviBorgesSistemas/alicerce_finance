import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../../../ui/sparkline.dart';
import '../investimentos_providers.dart';

/// "Histórico de saldos" de um ativo, no painel de edição: um minigráfico e
/// os últimos saldos registrados, do mais novo para o mais antigo.
class BalanceHistorySection extends ConsumerWidget {
  const BalanceHistorySection({super.key, required this.investmentId});

  final String investmentId;

  static const _shownPoints = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final points = [
      for (final point
          in ref.watch(investmentBalanceHistoryProvider).value ?? const [])
        if (point.investmentId == investmentId) point,
    ];
    if (points.isEmpty) return const SizedBox.shrink();

    final latestFirst = points.reversed.take(_shownPoints).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Histórico de saldos',
                style: AppTypography.small(
                  weight: FontWeight.w700,
                ).copyWith(color: colors.ink),
              ),
            ),
            Sparkline(
              values: [for (final point in points) point.balance],
              color: colors.forest3,
            ),
          ],
        ),
        for (final point in latestFirst)
          Row(
            children: [
              Expanded(
                child: Text(
                  Formatters.date(point.date),
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ),
              MoneyText(point.balance, size: 13),
            ],
          ),
      ],
    );
  }
}
