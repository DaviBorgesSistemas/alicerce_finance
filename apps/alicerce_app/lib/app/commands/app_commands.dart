import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/backup/backup_actions.dart';
import '../../features/busca/search_result.dart';
import '../../features/busca/shortcuts_help_dialog.dart';
import '../../features/lancamentos/importacao/import_statement_panel.dart';
import '../../features/lancamentos/lancamentos_controller.dart';
import '../../features/lancamentos/transaction_actions.dart';
import '../../features/lancamentos/widgets/entry_panel.dart';
import '../navigation/destinations.dart';
import 'app_command.dart';

/// Executa o que a busca global e os atalhos de teclado pedem: ir para uma
/// tela, abrir um painel, filtrar os lançamentos.
///
/// Lê as dependências na criação, como as outras classes de ação do app, para
/// continuar funcionando depois que a janela que a criou (a busca) fechou.
/// [context] precisa continuar na tela: é por ele que se navega e se abrem os
/// painéis.
final class AppCommands {
  AppCommands(this._context, WidgetRef ref)
    : _lancamentos = ref.read(lancamentosControllerProvider.notifier),
      _transactionActions = TransactionActions(ref),
      _backupActions = BackupActions(ref);

  final BuildContext _context;
  final LancamentosController _lancamentos;
  final TransactionActions _transactionActions;
  final BackupActions _backupActions;

  /// Faz o que o resultado escolhido na busca promete.
  void perform(SearchTarget target) {
    switch (target) {
      case GoToDestination(:final destination):
        goTo(destination);
      case RunCommand(:final command):
        run(command);
      case ShowCategory(:final category):
        _showLancamentos(TransactionFilter(categoryId: category.id));
      case ShowMeans(:final option) when option.isCard:
        goTo(Destination.contas);
      case ShowMeans(:final option):
        _showLancamentos(TransactionFilter(meansId: option.means.id));
      case OpenTransaction(:final transaction):
        _openTransaction(transaction);
    }
  }

  void run(AppCommand command) {
    switch (command) {
      case AppCommand.newTransaction:
        _goToLancamentos();
        showNewEntryPanel(_context).ignore();
      case AppCommand.newTransfer:
        _goToLancamentos();
        showNewEntryPanel(_context, startsAsTransfer: true).ignore();
      case AppCommand.importStatement:
        _goToLancamentos();
        showImportStatementPanel(_context).ignore();
      case AppCommand.exportBackup:
        _backupActions.exportBackup(_context).ignore();
      case AppCommand.showShortcuts:
        showShortcutsHelp(_context).ignore();
    }
  }

  void goTo(Destination destination) =>
      GoRouter.of(_context).go(destination.path);

  void _goToLancamentos() => goTo(Destination.lancamentos);

  void _showLancamentos(TransactionFilter filter) {
    _lancamentos.showFiltered(filter);
    _goToLancamentos();
  }

  void _openTransaction(Transaction transaction) {
    _lancamentos.showMonthWithoutFilters(Month.of(transaction.date));
    _goToLancamentos();
    _transactionActions.edit(_context, transaction).ignore();
  }
}
