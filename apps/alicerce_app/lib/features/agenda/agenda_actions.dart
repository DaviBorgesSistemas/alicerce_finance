import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/commands/app_commands.dart';
import '../../app/navigation/destinations.dart';
import '../../app/session/repositories.dart';
import '../../ui/format/formatters.dart';
import '../../ui/undo_snack_bar.dart';
import '../busca/search_result.dart';
import '../contas/widgets/statement_panel.dart';
import '../lancamentos/lancamentos_providers.dart';
import '../lancamentos/widgets/entry_panel.dart';

/// O que se faz pela agenda e pelos previstos: lançar um previsto (ou
/// todos), abrir a fatura de um vencimento, abrir um lançamento.
///
/// Só lê as dependências no clique, como as outras ações de tela.
final class AgendaActions {
  const AgendaActions(this._context, this._ref);

  final BuildContext _context;
  final WidgetRef _ref;

  /// Previsto: abre o "Novo lançamento" preenchido, para conferir o valor
  /// e a data. Vencimento ou fechamento: abre a fatura.
  void openEvent(AgendaEvent event) {
    switch (event) {
      case ExpectedTransactionEvent(:final expected):
        launchExpected(expected);
      case StatementDueEvent(:final card, :final statement):
        showStatementPanel(
          _context,
          card: card,
          month: statement.cycle.month,
        ).ignore();
      case StatementClosingEvent(:final card, :final cycle):
        showStatementPanel(_context, card: card, month: cycle.month).ignore();
      case DebtInstallmentEvent():
        GoRouter.of(_context).go(Destination.patrimonio.path);
      case PolicyRenewalEvent():
        GoRouter.of(_context).go(Destination.protecao.path);
    }
  }

  void launchExpected(ExpectedTransaction expected) =>
      showNewEntryPanel(_context, draft: expected.toDraft()).ignore();

  /// Grava todos os previstos de uma vez, com "Desfazer".
  Future<void> launchAll(List<ExpectedTransaction> expected) async {
    final messenger = ScaffoldMessenger.of(_context);
    final repository = _ref.read(transactionRepositoryProvider);
    final List<String> createdIds;
    try {
      createdIds = await repository.createAll([
        for (final transaction in expected) transaction.toDraft(),
      ]);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível lançar os previstos. Nada foi gravado; tente '
            'de novo.',
          ),
        ),
      );
      return;
    }
    showUndoSnackBarOn(
      messenger,
      message:
          '${Formatters.count(expected.length, 'previsto lançado', 'previstos lançados')}.',
      onUndo: () => repository.delete(createdIds).ignore(),
    );
  }

  /// Vai ao mês do lançamento, em Lançamentos, e abre a edição dele.
  void openTransaction(Transaction transaction) =>
      AppCommands(_context, _ref).perform(OpenTransaction(transaction));

  /// "Novo lançamento" já com a data do dia escolhido no calendário.
  void newTransactionOn(DateTime day) {
    final options = _ref.read(paymentMeansOptionsProvider).value ?? const [];
    showNewEntryPanel(
      _context,
      draft: TransactionDraft(
        direction: TransactionDirection.expense,
        amount: null,
        date: day,
        means: options.isEmpty ? null : options.first.means,
      ),
    ).ignore();
  }
}
