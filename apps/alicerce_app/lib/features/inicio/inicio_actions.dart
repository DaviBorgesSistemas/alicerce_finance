import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/commands/app_command.dart';
import '../../app/commands/app_commands.dart';
import '../../app/navigation/destinations.dart';
import '../busca/search_result.dart';
import '../lancamentos/lancamentos_controller.dart';
import 'health_texts.dart';
import 'inicio_providers.dart';

/// O que os botões e links da tela Início fazem: levam a outra tela, às
/// vezes já filtrada, ou abrem um painel.
///
/// Só lê as dependências no clique: montar a tela não pode depender de
/// tudo o que um comando um dia vai usar (o backup, por exemplo).
final class InicioActions {
  const InicioActions(this._context, this._ref);

  final BuildContext _context;
  final WidgetRef _ref;

  AppCommands get _commands => AppCommands(_context, _ref);

  void perform(HealthAction action) {
    switch (action) {
      case HealthAction.openPlan:
        goTo(Destination.plano);
      case HealthAction.viewDebts:
      case HealthAction.registerAssets:
        goTo(Destination.patrimonio);
      case HealthAction.allocate:
        goTo(Destination.investimentos);
      case HealthAction.viewProjects:
      case HealthAction.viewFuture:
      case HealthAction.openFuture:
        goTo(Destination.futuro);
      case HealthAction.categorize:
        _ref.read(lancamentosControllerProvider.notifier)
          ..showMonth(_ref.read(homeMonthProvider))
          ..showFiltered(const TransactionFilter(onlyUncategorized: true));
        goTo(Destination.lancamentos);
    }
  }

  void goTo(Destination destination) =>
      GoRouter.of(_context).go(destination.path);

  /// Vai ao mês do lançamento e abre a edição dele.
  void openTransaction(Transaction transaction) =>
      _commands.perform(OpenTransaction(transaction));

  void newTransaction() => _commands.run(AppCommand.newTransaction);
}
