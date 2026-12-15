import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../patrimonio_controller.dart';
import '../patrimonio_providers.dart';
import 'net_worth_line_chart.dart';

/// "Evolução do patrimônio líquido": uma fotografia por mês, gravada pelo
/// app a cada mudança nos ativos e nas dívidas. Mês sem fotografia não
/// aparece: o gráfico só mostra o que foi registrado de verdade.
class NetWorthEvolutionCard extends ConsumerWidget {
  const NetWorthEvolutionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(netWorthRangeProvider);
    final snapshots = ref.watch(netWorthSnapshotsProvider);
    final through = Month.of(ref.watch(clockProvider)());
    return AppCard(
      title: 'Evolução do patrimônio líquido',
      trailing: SegmentedButton<NetWorthRange>(
        segments: [
          for (final option in NetWorthRange.values)
            ButtonSegment(value: option, label: Text(option.label)),
        ],
        selected: {range},
        showSelectedIcon: false,
        onSelectionChanged: (selection) =>
            ref.read(netWorthRangeProvider.notifier).show(selection.single),
      ),
      child: switch (snapshots) {
        AsyncError() => LoadError(
          message: 'Não foi possível carregar o histórico do patrimônio.',
          onRetry: () => ref.invalidate(netWorthSnapshotsProvider),
        ),
        AsyncData(:final value) => _Content(
          points: netWorthEvolution(
            value,
            through: through,
            months: range.months,
          ),
          range: range,
        ),
        _ => const SkeletonLines(count: 1, lineHeight: 200),
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.points, required this.range});

  final List<NetWorthSnapshot> points;
  final NetWorthRange range;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (points.length < 2) {
      return Text(
        points.isEmpty
            ? 'O histórico começa a ser registrado a partir de agora: a cada '
                  'mudança nos ativos ou nas dívidas, o app guarda o patrimônio '
                  'do mês.'
            : 'Por enquanto há só o registro de '
                  '${Formatters.month(points.single.month)} '
                  '(${Formatters.money(points.single.net)}). O gráfico '
                  'aparece quando houver dois meses registrados.',
        style: AppTypography.body().copyWith(color: colors.muted),
      );
    }
    final first = points.first;
    final last = points.last;
    final summary = _summary(first, last);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MoneyText(last.net, size: 24, tone: MoneyTone.signed),
            _Variation(first: first, last: last),
          ],
        ),
        Semantics(
          label: summary,
          child: NetWorthLineChart(points: points),
        ),
        Text(
          'Cada ponto é o patrimônio líquido registrado no mês. Meses em que '
          'nada foi registrado ficam de fora.',
          style: AppTypography.small().copyWith(color: colors.muted),
        ),
      ],
    );
  }

  /// "De nov/2026 a dez/2026 o patrimônio líquido subiu R$ X, de R$ A para
  /// R$ B."
  static String _summary(NetWorthSnapshot first, NetWorthSnapshot last) {
    final change = last.net - first.net;
    final direction = change.isNegative ? 'caiu' : 'subiu';
    return 'De ${Formatters.month(first.month)} a '
        '${Formatters.month(last.month)} o patrimônio líquido $direction '
        '${Formatters.money(change.abs())}, de ${Formatters.money(first.net)} '
        'para ${Formatters.money(last.net)}.';
  }
}

/// "+R$ 8.500,00 (4,2%) em 6 meses", com seta e sinal além da cor.
class _Variation extends StatelessWidget {
  const _Variation({required this.first, required this.last});

  final NetWorthSnapshot first;
  final NetWorthSnapshot last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final change = last.net - first.net;
    final isUp = !change.isNegative;
    final color = isUp ? colors.positive : colors.negative;
    final months = first.month.monthsUntil(last.month);
    final percent = first.net.isZero
        ? ''
        : ' (${Formatters.percent(change.cents.abs() / first.net.cents.abs())})';
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(
          isUp ? LucideIcons.trendingUp : LucideIcons.trendingDown,
          size: 16,
          color: color,
        ),
        Text(
          '${isUp ? '+' : '\u2212'}${Formatters.money(change.abs())}$percent '
          'em ${Formatters.count(months, 'mês', 'meses')}',
          style: AppTypography.small(
            weight: FontWeight.w700,
          ).copyWith(color: color),
        ),
      ],
    );
  }
}
