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
import 'account_entry.dart';
import 'account_form.dart';
import 'balance_form.dart';

/// Coluna "Contas": total, lista de contas e o botão de cadastrar.
class AccountsSection extends ConsumerWidget {
  const AccountsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final people = ref.watch(peopleProvider);
    final loadedPeople = people.value;

    void openNewAccountForm() =>
        showAccountForm(context, people: loadedPeople ?? const []);

    final Widget content;
    if (accounts.hasError || people.hasError) {
      content = LoadError(
        message: 'Não foi possível carregar as contas.',
        onRetry: () {
          ref.invalidate(accountsProvider);
          ref.invalidate(peopleProvider);
        },
      );
    } else if (accounts.value case final loaded? when loadedPeople != null) {
      content = loaded.isEmpty
          ? EmptyState(
              icon: LucideIcons.wallet,
              message:
                  'Nenhuma conta cadastrada.\nCadastre as contas da família '
                  'para acompanhar os saldos.',
              action: FilledButton.icon(
                onPressed: openNewAccountForm,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Cadastrar conta'),
              ),
            )
          : _AccountList(accounts: loaded, people: loadedPeople);
    } else {
      content = const SkeletonLines();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Contas',
          actions: [
            IconButton(
              tooltip: 'Nova conta',
              icon: const Icon(LucideIcons.circlePlus),
              onPressed: loadedPeople == null ? null : openNewAccountForm,
            ),
          ],
        ),
        AppCard(padding: EdgeInsets.zero, child: content),
      ],
    );
  }
}

class _AccountList extends ConsumerWidget {
  const _AccountList({required this.accounts, required this.people});

  final List<Account> accounts;
  final List<Person> people;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final total = Money.sum(accounts.map((account) => account.balance));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryBox(
          lines: [
            (
              label: 'Total em contas',
              value: MoneyText(total, size: 15, weight: FontWeight.w800),
            ),
          ],
        ),
        for (final account in accounts)
          AccountEntry(
            key: ValueKey(account.id),
            account: account,
            ownerName: ownerNameOf(account.ownerPersonId, people),
            isBalanceStale: account.isBalanceStale(now),
            onEdit: () =>
                showAccountForm(context, people: people, existing: account),
            onDelete: () => _delete(context, ref, account),
            onUpdateBalance: () => showBalanceForm(context, account: account),
          ),
      ],
    );
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  static Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final repository = ref.read(accountRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.delete(account.id);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir a conta.')),
      );
      return;
    }
    if (!context.mounted) return;
    showUndoSnackBar(
      context,
      message: 'Conta ${account.displayName} excluída.',
      onUndo: () => repository.restore(account.id),
    );
  }
}
