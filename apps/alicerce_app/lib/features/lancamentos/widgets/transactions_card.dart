import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/skeleton_lines.dart';
import '../../../ui/format/formatters.dart';
import '../../categorias/categories_provider.dart';
import '../importacao/import_statement_panel.dart';
import '../lancamentos_controller.dart';
import '../lancamentos_providers.dart';
import '../payment_means_option.dart';
import '../transaction_actions.dart';
import '../transaction_listing.dart';
import 'bulk_actions_bar.dart';
import 'entry_panel.dart';
import 'filter_bar.dart';
import 'transaction_row.dart';
import 'transaction_table_header.dart';
import 'transaction_table_layout.dart';
import 'transactions_footer.dart';
import 'transactions_toolbar.dart';

/// O cartão da tabela de lançamentos, como um grupo de slivers: as linhas
/// são construídas só quando aparecem na tela.
class TransactionsCard extends ConsumerWidget {
  const TransactionsCard({super.key, required this.layout});

  final TransactionTableLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final view = ref.watch(lancamentosControllerProvider);
    final controller = ref.read(lancamentosControllerProvider.notifier);
    final listing = ref.watch(transactionListingProvider);
    final meansOptions = ref.watch(paymentMeansOptionsProvider);
    final loaded = listing.value;

    return DecoratedSliver(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppSizes.radius),
        boxShadow: AppShadows.card,
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: TransactionsToolbar(
              month: view.month,
              onPreviousMonth: controller.showPreviousMonth,
              onNextMonth: controller.showNextMonth,
              isFilterBarOpen: view.isFilterBarOpen,
              isFilterActive: view.filter.isActive,
              onToggleFilters: controller.toggleFilterBar,
              onImportStatement: () =>
                  showImportStatementPanel(context).ignore(),
              onNewTransfer: () =>
                  showNewEntryPanel(context, startsAsTransfer: true).ignore(),
              onNewTransaction: () => showNewEntryPanel(context).ignore(),
              uncategorizedCount: loaded?.uncategorizedCount ?? 0,
              isShowingOnlyUncategorized: view.filter.onlyUncategorized,
              onToggleOnlyUncategorized: controller.toggleOnlyUncategorized,
            ),
          ),
          if (view.isFilterBarOpen)
            SliverToBoxAdapter(
              child: FilterBar(
                filter: view.filter,
                categories: ref.watch(categoriesProvider).value ?? const [],
                meansOptions: meansOptions.value ?? const [],
                onChanged: controller.updateFilter,
                onClear: controller.clearFilters,
              ),
            ),
          if (loaded != null && loaded.selected.isNotEmpty)
            SliverToBoxAdapter(child: _BulkActions(listing: loaded)),
          ..._body(context, ref, listing, meansOptions.value ?? const []),
        ],
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<TransactionListing> listing,
    List<PaymentMeansOption> meansOptions,
  ) {
    final controller = ref.read(lancamentosControllerProvider.notifier);
    final view = ref.watch(lancamentosControllerProvider);
    final loaded = listing.value;
    if (listing.hasError) {
      return [
        SliverToBoxAdapter(
          child: LoadError(
            message: 'Não foi possível carregar os lançamentos.',
            onRetry: () => ref.invalidate(monthTransactionsProvider),
          ),
        ),
      ];
    }
    if (loaded == null) {
      return const [
        SliverToBoxAdapter(child: SkeletonLines(count: 5, lineHeight: 44)),
      ];
    }
    if (loaded.isMonthEmpty) {
      return [
        SliverToBoxAdapter(
          child: _EmptyMonth(
            month: view.month,
            hasMeans: meansOptions.isNotEmpty,
          ),
        ),
      ];
    }
    if (loaded.visible.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: LucideIcons.searchX,
            message: 'Nenhum lançamento com os filtros ativos.',
            action: OutlinedButton.icon(
              onPressed: controller.clearFilters,
              icon: const Icon(LucideIcons.x, size: 16),
              label: const Text('Limpar filtros'),
            ),
          ),
        ),
      ];
    }
    return [
      if (!layout.isCards)
        SliverToBoxAdapter(
          child: TransactionTableHeader(
            layout: layout,
            sort: view.sort,
            onSort: controller.sortBy,
            areAllSelected: loaded.areAllVisibleSelected,
            onSelectAll: (isSelected) => isSelected
                ? controller.selectAll(loaded.visible.map((t) => t.id))
                : controller.clearSelection(),
          ),
        ),
      SliverList.builder(
        itemCount: loaded.visible.length,
        itemBuilder: (context, index) => _Row(
          transaction: loaded.visible[index],
          listing: loaded,
          meansOptions: meansOptions,
          layout: layout,
        ),
      ),
      SliverToBoxAdapter(
        child: TransactionsFooter(
          count: loaded.visible.length,
          total: loaded.visibleTotal,
        ),
      ),
    ];
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    required this.transaction,
    required this.listing,
    required this.meansOptions,
    required this.layout,
  });

  final Transaction transaction;
  final TransactionListing listing;
  final List<PaymentMeansOption> meansOptions;
  final TransactionTableLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(lancamentosControllerProvider.notifier);
    final isSelected = ref.watch(
      lancamentosControllerProvider.select(
        (view) => view.selectedIds.contains(transaction.id),
      ),
    );
    final category = listing.categoriesById[transaction.categoryId];
    TransactionActions actions() => TransactionActions(ref);

    return TransactionRow(
      key: ValueKey(transaction.id),
      transaction: transaction,
      category: category == null ? null : categoryOptionOf(category),
      means: findPaymentMeansOption(meansOptions, transaction.means),
      layout: layout,
      isSelected: isSelected,
      onSelectedChanged: (selected) =>
          controller.setSelected(transaction.id, isSelected: selected),
      onEdit: () => actions().edit(context, transaction),
      onDuplicate: () => actions().duplicate(context, transaction),
      onDelete: () => actions().delete(context, [transaction.id]),
      onAddTag: () => actions().addTag(context, [transaction.id]),
      onPickCategory: transaction.isTransfer
          ? null
          : () => actions().categorize(
              context,
              [transaction.id],
              currentCategoryId: transaction.categoryId,
              similarityKey: SimilarityKey.of(transaction),
            ),
    );
  }
}

class _BulkActions extends ConsumerWidget {
  const _BulkActions({required this.listing});

  final TransactionListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = [for (final transaction in listing.selected) transaction.id];
    TransactionActions actions() => TransactionActions(ref);
    return BulkActionsBar(
      selectedCount: ids.length,
      onCategorize: () => actions().categorize(context, ids),
      onAddTag: () => actions().addTag(context, ids),
      onDelete: () => actions().delete(context, ids),
      onClearSelection: ref
          .read(lancamentosControllerProvider.notifier)
          .clearSelection,
    );
  }
}

/// Mês sem lançamentos. Sem contas nem cartões, não há onde lançar: o
/// primeiro passo é cadastrar um.
class _EmptyMonth extends StatelessWidget {
  const _EmptyMonth({required this.month, required this.hasMeans});

  final Month month;
  final bool hasMeans;

  @override
  Widget build(BuildContext context) {
    if (!hasMeans) {
      return EmptyState(
        icon: LucideIcons.wallet,
        message:
            'Para lançar, cadastre primeiro uma conta ou um cartão.\n'
            'Cada lançamento acontece numa conta ou num cartão.',
        action: FilledButton.icon(
          onPressed: () => context.go(Destination.contas.path),
          icon: const Icon(LucideIcons.wallet, size: 18),
          label: const Text('Ir para Contas e cartões'),
        ),
      );
    }
    return EmptyState(
      icon: LucideIcons.arrowLeftRight,
      message:
          'Nenhum lançamento em ${Formatters.month(month)}.\n'
          'Registre as entradas e saídas para ver para onde vai o dinheiro.',
      action: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: () => showNewEntryPanel(context).ignore(),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Novo lançamento'),
          ),
          OutlinedButton.icon(
            onPressed: () => showImportStatementPanel(context).ignore(),
            icon: const Icon(LucideIcons.upload, size: 17),
            label: const Text('Importar extrato'),
          ),
        ],
      ),
    );
  }
}
