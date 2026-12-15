import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/session/repositories.dart';
import '../../../ui/app_card.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/money_text.dart';
import '../../../ui/section_header.dart';
import '../../../ui/skeleton_lines.dart';
import '../../../ui/summary_box.dart';
import '../../../ui/undo_snack_bar.dart';
import '../../familia/people_provider.dart';
import '../contas_providers.dart';
import '../owner_names.dart';
import 'credit_card_entry.dart';
import 'credit_card_form.dart';
import 'statement_panel.dart';

/// Coluna "Cartões": limite total, lista de cartões e o botão de cadastrar.
class CreditCardsSection extends ConsumerWidget {
  const CreditCardsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(creditCardsProvider);
    final accounts = ref.watch(accountsProvider);
    final people = ref.watch(peopleProvider);
    final totals = ref.watch(statementTotalsProvider);
    final loadedAccounts = accounts.value;
    final loadedPeople = people.value;
    final canOpenForm = loadedAccounts != null && loadedPeople != null;

    void openNewCardForm() => showCreditCardForm(
      context,
      people: loadedPeople ?? const [],
      accounts: loadedAccounts ?? const [],
    );

    final Widget content;
    if (cards.hasError ||
        accounts.hasError ||
        people.hasError ||
        totals.hasError) {
      content = LoadError(
        message: 'Não foi possível carregar os cartões.',
        onRetry: () {
          ref.invalidate(creditCardsProvider);
          ref.invalidate(accountsProvider);
          ref.invalidate(peopleProvider);
          ref.invalidate(statementTotalsProvider);
        },
      );
    } else if (cards.value case final loaded?
        when canOpenForm && totals.hasValue) {
      content = loaded.isEmpty
          ? EmptyState(
              icon: LucideIcons.creditCard,
              message:
                  'Nenhum cartão cadastrado.\nCom o dia de fechamento, cada '
                  'compra entra na fatura certa.',
              action: FilledButton.icon(
                onPressed: openNewCardForm,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Cadastrar cartão'),
              ),
            )
          : _CreditCardList(
              cards: loaded,
              accounts: loadedAccounts,
              people: loadedPeople,
              totals: totals.requireValue,
            );
    } else {
      content = const SkeletonLines();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Cartões',
          actions: [
            IconButton(
              tooltip: 'Novo cartão',
              icon: const Icon(LucideIcons.circlePlus),
              onPressed: canOpenForm ? openNewCardForm : null,
            ),
          ],
        ),
        AppCard(padding: EdgeInsets.zero, child: content),
      ],
    );
  }
}

class _CreditCardList extends ConsumerWidget {
  const _CreditCardList({
    required this.cards,
    required this.accounts,
    required this.people,
    required this.totals,
  });

  final List<CreditCard> cards;
  final List<Account> accounts;
  final List<Person> people;
  final List<StatementTotals> totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(clockProvider)();
    final totalLimit = Money.sum(cards.map((card) => card.limit));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryBox(
          lines: [
            (
              label: 'Limite total',
              value: MoneyText(totalLimit, size: 15, weight: FontWeight.w800),
            ),
          ],
        ),
        for (final card in cards)
          CreditCardEntry(
            key: ValueKey(card.id),
            card: card,
            ownerName: ownerNameOf(card.ownerPersonId, people),
            paymentAccountName: _accountName(card.paymentAccountId),
            usage: CardUsage(card: card, totals: totals, today: today),
            onOpenStatement: (month) =>
                showStatementPanel(context, card: card, month: month),
            onEdit: () => showCreditCardForm(
              context,
              people: people,
              accounts: accounts,
              existing: card,
            ),
            onDelete: () => _delete(context, ref, card),
          ),
      ],
    );
  }

  /// Nome da conta que paga a fatura; `null` se não definida ou excluída.
  String? _accountName(String? accountId) {
    for (final account in accounts) {
      if (account.id == accountId) return account.displayName;
    }
    return null;
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  static Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CreditCard card,
  ) async {
    final repository = ref.read(creditCardRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.delete(card.id);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir o cartão.')),
      );
      return;
    }
    if (!context.mounted) return;
    showUndoSnackBar(
      context,
      message: 'Cartão ${card.name} excluído.',
      onUndo: () => repository.restore(card.id),
    );
  }
}
