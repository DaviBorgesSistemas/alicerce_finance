import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/commands/app_command.dart';
import '../../app/navigation/destinations.dart';
import '../../ui/category_icons.dart';
import '../../ui/format/formatters.dart';
import '../lancamentos/payment_means_option.dart';
import 'search_result.dart';

/// Quantas categorias a busca mostra de uma vez.
const maxCategoryResults = 6;

/// Monta a lista da busca global para o texto digitado.
///
/// Sem texto, só as ações e as telas (um menu de atalhos). Com texto, entram
/// também as categorias, as contas e os cartões que combinam e os
/// [transactions] já encontrados pelo repositório. A comparação não
/// diferencia maiúsculas nem acentos.
List<SearchResult> buildSearchResults({
  required String query,
  required List<Category> categories,
  required List<PaymentMeansOption> meansOptions,
  required List<Transaction> transactions,
}) {
  final searchKey = normalizeForSearch(query);
  bool matches(String text) =>
      searchKey.isEmpty || normalizeForSearch(text).contains(searchKey);
  final hasQuery = searchKey.isNotEmpty;

  return [
    for (final command in AppCommand.values)
      if (matches(command.label))
        SearchResult(
          section: SearchSection.actions,
          title: command.label,
          icon: command.icon,
          shortcutKey: command.shortcutKey,
          target: RunCommand(command),
        ),
    for (final destination in Destination.values)
      if (matches(destination.label) || matches(destination.subtitle))
        SearchResult(
          section: SearchSection.screens,
          title: destination.label,
          subtitle: destination.subtitle,
          icon: destination.icon,
          target: GoToDestination(destination),
        ),
    if (hasQuery) ...[
      for (final category
          in categories
              .where(
                (category) =>
                    matches(category.name) || matches(category.description),
              )
              .take(maxCategoryResults))
        SearchResult(
          section: SearchSection.categories,
          title: category.name,
          subtitle: 'Ver lançamentos de ${category.group.name}',
          icon: categoryIcon(category.iconName),
          target: ShowCategory(category),
        ),
      for (final option in meansOptions.where((o) => matches(o.label)))
        SearchResult(
          section: SearchSection.means,
          title: option.label,
          subtitle: option.isCard
              ? 'Ver fatura e limite'
              : 'Ver lançamentos desta conta',
          icon: option.isCard ? LucideIcons.creditCard : LucideIcons.landmark,
          target: ShowMeans(option),
        ),
      for (final transaction in transactions)
        SearchResult(
          section: SearchSection.transactions,
          title: _titleOf(transaction),
          subtitle: _subtitleOf(transaction, meansOptions),
          icon: LucideIcons.receipt,
          amount: transaction.amount,
          target: OpenTransaction(transaction),
        ),
    ],
  ];
}

String _titleOf(Transaction transaction) => transaction.description.isNotEmpty
    ? transaction.description
    : transaction.merchant;

/// "13/12/2026 · Padaria" ou, sem estabelecimento, "13/12/2026 · Nubank".
String _subtitleOf(
  Transaction transaction,
  List<PaymentMeansOption> meansOptions,
) {
  final where =
      transaction.description.isNotEmpty && transaction.merchant.isNotEmpty
      ? transaction.merchant
      : findPaymentMeansOption(meansOptions, transaction.means)?.label ?? '';
  final date = Formatters.date(transaction.date);
  return where.isEmpty ? date : '$date · $where';
}
