import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../../agenda/agenda_actions.dart';
import '../../agenda/agenda_providers.dart';
import '../lancamentos_controller.dart';

/// "Previstos para dezembro": recorrências dos meses anteriores que ainda
/// não foram lançadas no mês (só no mês atual e nos seguintes). Fechado,
/// mostra quantos são e o total; aberto, cada um com "Lançar" e o botão
/// "Lançar todos". Sem previstos, não aparece.
class ExpectedTransactionsCard extends ConsumerWidget {
  const ExpectedTransactionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(lancamentosControllerProvider);
    final expected = ref.watch(expectedTransactionsProvider(view.month)).value;
    if (expected == null || expected.isEmpty) return const SizedBox.shrink();

    final labels = ref.watch(agendaLabelsProvider);
    final actions = AgendaActions(context, ref);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            _Header(
              month: view.month,
              expected: expected,
              isOpen: view.isShowingExpected,
              onToggle: ref
                  .read(lancamentosControllerProvider.notifier)
                  .toggleExpected,
              onLaunchAll: () => actions.launchAll(expected),
            ),
            if (view.isShowingExpected)
              for (final transaction in expected)
                _ExpectedRow(
                  expected: transaction,
                  category: labels.categories[transaction.categoryId],
                  meansLabel: labels.means[transaction.means.id] ?? '',
                  onLaunch: () => actions.launchExpected(transaction),
                ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.month,
    required this.expected,
    required this.isOpen,
    required this.onToggle,
    required this.onLaunchAll,
  });

  final Month month;
  final List<ExpectedTransaction> expected;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onLaunchAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = Money.sum(expected.map((transaction) => transaction.amount));
    final count = Formatters.count(
      expected.length,
      'recorrência dos meses anteriores ainda não lançada',
      'recorrências dos meses anteriores ainda não lançadas',
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: colors.blue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(LucideIcons.clock, size: 16, color: colors.blue),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Previstos para ${Formatters.monthName(month)}',
                    style: AppTypography.cardTitle().copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                Text(
                  '$count · ${Formatters.money(total)}',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (isOpen)
              OutlinedButton.icon(
                onPressed: onLaunchAll,
                icon: const Icon(LucideIcons.check, size: 16),
                label: const Text('Lançar todos'),
              ),
            TextButton(
              onPressed: onToggle,
              child: Text(isOpen ? 'Ocultar' : 'Mostrar'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExpectedRow extends StatelessWidget {
  const _ExpectedRow({
    required this.expected,
    required this.category,
    required this.meansLabel,
    required this.onLaunch,
  });

  final ExpectedTransaction expected;
  final CategoryOption? category;
  final String meansLabel;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = [
      Formatters.shortWeekdayAndDate(expected.date),
      if (meansLabel.isNotEmpty) meansLabel,
    ].join(' · ');
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          spacing: 12,
          children: [
            CategoryBubble(category: category, size: 30),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expected.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(
                      weight: FontWeight.w600,
                    ).copyWith(color: colors.ink2),
                  ),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.small().copyWith(color: colors.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MoneyText(expected.amount, tone: MoneyTone.signed),
                Text(
                  'média',
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
            OutlinedButton(onPressed: onLaunch, child: const Text('Lançar')),
          ],
        ),
      ),
    );
  }
}
