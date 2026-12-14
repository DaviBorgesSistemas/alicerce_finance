import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';

import '../../app/commands/app_command.dart';
import '../../app/navigation/destinations.dart';
import '../lancamentos/payment_means_option.dart';

/// O grupo em que um resultado aparece na busca, na ordem em que os grupos
/// são mostrados. As ações vêm primeiro: são poucas e, com o campo vazio,
/// ficariam escondidas atrás da lista de telas.
enum SearchSection {
  actions('Ações'),
  screens('Telas'),
  categories('Categorias'),
  means('Contas e cartões'),
  transactions('Lançamentos');

  const SearchSection(this.label);

  final String label;
}

/// O que acontece quando o usuário escolhe um resultado.
sealed class SearchTarget {
  const SearchTarget();
}

final class GoToDestination extends SearchTarget {
  const GoToDestination(this.destination);

  final Destination destination;
}

final class RunCommand extends SearchTarget {
  const RunCommand(this.command);

  final AppCommand command;
}

/// Mostra, em Lançamentos, só os lançamentos da categoria.
final class ShowCategory extends SearchTarget {
  const ShowCategory(this.category);

  final Category category;
}

/// Conta: Lançamentos filtrados por ela. Cartão: tela Contas e cartões, onde
/// estão a fatura e o limite.
final class ShowMeans extends SearchTarget {
  const ShowMeans(this.option);

  final PaymentMeansOption option;
}

/// Abre o lançamento para edição, no mês dele.
final class OpenTransaction extends SearchTarget {
  const OpenTransaction(this.transaction);

  final Transaction transaction;
}

/// Uma linha da lista de resultados da busca.
final class SearchResult {
  const SearchResult({
    required this.section,
    required this.title,
    required this.icon,
    required this.target,
    this.subtitle,
    this.amount,
    this.shortcutKey,
  });

  final SearchSection section;
  final String title;
  final String? subtitle;
  final IconData icon;
  final SearchTarget target;

  /// Só nos lançamentos: o valor, com sinal.
  final Money? amount;

  /// Só nas ações que têm atalho de teclado.
  final String? shortcutKey;
}
