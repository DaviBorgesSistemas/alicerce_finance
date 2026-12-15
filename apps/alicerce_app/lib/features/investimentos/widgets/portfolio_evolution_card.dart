import 'dart:math' as math;

import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/chart_axis.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../investimentos_providers.dart';

/// "Evolução da carteira": o total no fim de cada mês, pelo histórico de
/// saldos. O valor muda com aportes, resgates e rendimento; o gráfico não
/// separa os três.
class PortfolioEvolutionCard extends ConsumerWidget {
  const PortfolioEvolutionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evolution = ref.watch(portfolioEvolutionProvider);
    return AppCard(
      title: 'Evolução da carteira',
      child: switch (evolution) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar o histórico de saldos.',
          onRetry: () => ref.invalidate(investmentBalanceHistoryProvider),
        ),
        AsyncData(:final value) when value.length >= 2 => _Content(
          totals: value,
        ),
        AsyncData() => const _NotEnoughHistory(),
        _ => const SkeletonLines(count: 1, lineHeight: 140),
      },
    );
  }
}

class _NotEnoughHistory extends StatelessWidget {
  const _NotEnoughHistory();

  @override
  Widget build(BuildContext context) => Text(
    'O gráfico aparece quando houver saldos de dois meses. Cada novo ativo, '
    'aporte, resgate ou atualização de saldo registra o saldo do dia.',
    style: AppTypography.body().copyWith(color: context.colors.muted),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.totals});

  final List<MonthlyPortfolioTotal> totals;

  static const _plotHeight = 160.0;
  static const _axisWidth = 72.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highest = Money.fromCents(
      totals.map((item) => item.total.cents).reduce(math.max),
    );
    final ticks = axisTicks(highest);
    final top = ticks.last;
    double heightOf(Money value) =>
        top.isZero ? 0 : value.cents / top.cents * _plotHeight;
    final caption = AppTypography.small().copyWith(color: colors.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          label: _summary(),
          excludeSemantics: true,
          child: SizedBox(
            height: _plotHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _axisWidth,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final tick in ticks)
                        Positioned(
                          right: 8,
                          bottom: heightOf(tick) - 8,
                          child: Text(
                            Formatters.moneyRounded(tick),
                            style: AppTypography.number(
                              size: 11,
                            ).copyWith(color: colors.muted),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      for (final tick in ticks)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: heightOf(tick),
                          child: Container(height: 1, color: colors.line),
                        ),
                      Positioned.fill(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 6,
                          children: [
                            for (final item in totals)
                              Expanded(
                                child: _MonthBar(
                                  height: heightOf(item.total),
                                  tooltip:
                                      '${Formatters.month(item.month)}: '
                                      '${Formatters.money(item.total)}',
                                  color: colors.forest3,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ExcludeSemantics(
          child: Row(
            children: [
              const SizedBox(width: _axisWidth),
              for (final item in totals)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 3, right: 3),
                    child: Text(
                      Formatters.monthShort(item.month),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.clip,
                      maxLines: 1,
                      style: caption,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text(_summary(), style: caption),
      ],
    );
  }

  /// "De nov/2026 a dez/2026 a carteira foi de R$ A para R$ B."
  String _summary() {
    final first = totals.first;
    final last = totals.last;
    final change = last.total - first.total;
    final direction = change.isNegative ? 'caiu' : 'subiu';
    return 'De ${Formatters.month(first.month)} a '
        '${Formatters.month(last.month)} o total foi de '
        '${Formatters.money(first.total)} para ${Formatters.money(last.total)} '
        '($direction ${Formatters.money(Money.fromCents(change.cents.abs()))}, '
        'contando aportes, resgates e rendimento).';
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.height,
    required this.tooltip,
    required this.color,
  });

  final double height;
  final String tooltip;
  final Color color;

  static const _maxWidth = 48.0;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: Tooltip(
      message: tooltip,
      child: Container(
        width: _maxWidth,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
    ),
  );
}
