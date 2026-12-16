import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation/destinations.dart';
import '../inicio/inicio_providers.dart';
import '../lancamentos/lancamentos_controller.dart';

/// Para onde cada alerta leva quando a pessoa clica nele, no sino ou no aviso
/// do Windows: a tela onde o problema se resolve.
final class AlertActions {
  const AlertActions(this._context, this._ref);

  final BuildContext _context;
  final WidgetRef _ref;

  void open(AppAlert alert) {
    switch (alert) {
      case UncategorizedTransactionsAlert():
        _ref.read(lancamentosControllerProvider.notifier)
          ..showMonth(_ref.read(homeMonthProvider))
          ..showFiltered(const TransactionFilter(onlyUncategorized: true));
        goTo(Destination.lancamentos);
      case GoalExceededAlert():
        goTo(Destination.plano);
      case StatementDueAlert() || CardLimitAlert() || StaleBalancesAlert():
        goTo(Destination.contas);
      case InstallmentDueAlert():
        goTo(Destination.patrimonio);
      case PolicyRenewalAlert():
        goTo(Destination.protecao);
    }
  }

  void goTo(Destination destination) =>
      GoRouter.of(_context).go(destination.path);
}
