import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/link_button.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/skeleton_lines.dart';
import '../../categorias/categories_provider.dart';
import '../../lancamentos/lancamentos_providers.dart';
import '../inicio_actions.dart';
import '../inicio_providers.dart';

/// "Últimos lançamentos": os cinco mais recentes de qualquer mês; clicar
/// abre a edição. "Novo lançamento" fica sempre embaixo.
class RecentTransactionsCard extends ConsumerWidget {
  const RecentTransactionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentTransactionsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final meansOptions = ref.watch(paymentMeansOptionsProvider).value ?? [];
    final actions = InicioActions(context, ref);
    final categoriesById = {
      for (final category in categories)
        category.id: categoryOptionOf(category),
    };
    final meansLabels = {
      for (final option in meansOptions) option.means.id: option.label,
    };

    return AppCard(
      title: 'Últimos lançamentos',
      trailing: LinkButton(
        label: 'Todos',
        onPressed: () => actions.goTo(Destination.lancamentos),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          switch (recent) {
            AsyncError() => LoadError(
              message: 'Não foi possível carregar os lançamentos.',
              onRetry: () => ref.invalidate(recentTransactionsProvider),
            ),
            AsyncData(:final value) when value.isEmpty => Text(
              'Nenhum lançamento ainda.',
              style: AppTypography.body().copyWith(color: context.colors.muted),
            ),
            AsyncData(:final value) => Column(
              children: [
                for (final transaction in value)
                  _RecentRow(
                    transaction: transaction,
                    category: categoriesById[transaction.categoryId],
                    meansLabel: meansLabels[transaction.means.id] ?? '',
                    onTap: () => actions.openTransaction(transaction),
                  ),
              ],
            ),
            _ => const SkeletonLines(count: 5, lineHeight: 40),
          },
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: actions.newTransaction,
            icon: const Icon(LucideIcons.plus, size: 15),
            label: const Text('Novo lançamento'),
          ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.transaction,
    required this.category,
    required this.meansLabel,
    required this.onTap,
  });

  final Transaction transaction;
  final CategoryOption? category;
  final String meansLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = [
      Formatters.date(transaction.date),
      if (meansLabel.isNotEmpty) meansLabel,
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          spacing: 12,
          children: [
            CategoryBubble(category: category, size: 30),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(weight: FontWeight.w600),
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
            MoneyText(transaction.amount, tone: MoneyTone.signed),
          ],
        ),
      ),
    );
  }
}
