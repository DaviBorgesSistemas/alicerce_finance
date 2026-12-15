import '../shared/money.dart';
import '../shared/month.dart';
import 'debt.dart';
import 'debt_type.dart';
import 'net_worth_component.dart';
import 'net_worth_part.dart';
import 'net_worth_snapshot.dart';
import 'possession.dart';
import 'possession_type.dart';

/// O patrimônio da família hoje: o que tem (investimentos, saldo nas contas
/// e bens) menos o que deve (financiamentos e dívidas).
///
/// ```dart
/// final netWorth = NetWorth(
///   investments: portfolio.total,
///   accountsBalance: accountsBalance,
///   possessions: possessions,
///   debts: debts,
/// );
/// netWorth.value; // ativos menos dívidas
/// ```
final class NetWorth {
  NetWorth({
    required this.investments,
    required this.accountsBalance,
    required Iterable<Possession> possessions,
    required Iterable<Debt> debts,
  }) : possessions = List.unmodifiable(possessions),
       debts = List.unmodifiable(debts);

  final Money investments;

  /// Soma dos saldos informados nas contas.
  final Money accountsBalance;
  final List<Possession> possessions;
  final List<Debt> debts;

  Money get possessionsTotal =>
      Money.sum(possessions.map((possession) => possession.value));

  /// Tudo o que a família tem: investimentos, contas e bens (PAT-05).
  Money get assets => investments + accountsBalance + possessionsTotal;

  Money get financingBalance => _debtBalance(DebtType.financing);
  Money get loanBalance => _debtBalance(DebtType.loan);

  /// Tudo o que a família deve.
  Money get debtsTotal => financingBalance + loanBalance;

  /// Patrimônio líquido: ativos menos dívidas; negativo se deve mais do que
  /// tem.
  Money get value => assets - debtsTotal;

  /// Falta cadastrar qualquer coisa que conte como ativo.
  bool get hasNoAssets => !assets.isPositive;

  /// Parte dos ativos comprometida com dívidas (0,3 = 30%); zero sem ativos.
  double get debtShareOfAssets => _shareOfAssets(debtsTotal);

  /// Parte dos ativos que gera renda: os investimentos (0,6 = 60%); zero sem
  /// ativos.
  double get incomeGeneratingShare => _shareOfAssets(investments);

  /// Dívidas com saldo devedor ainda não informado (PAT-04).
  List<Debt> get debtsMissingBalance => [
    for (final debt in debts)
      if (debt.isMissingBalance) debt,
  ];

  /// As fatias dos ativos para a rosca (PAT-06): na ordem de
  /// [NetWorthComponent], sem as que estão zeradas.
  List<NetWorthPart> composition() {
    final amounts = {
      NetWorthComponent.investments: investments,
      NetWorthComponent.accounts: accountsBalance,
      NetWorthComponent.realEstate: _possessionsOf(PossessionType.realEstate),
      NetWorthComponent.vehicles: _possessionsOf(PossessionType.vehicle),
      NetWorthComponent.otherPossessions: _possessionsOf(PossessionType.other),
    };
    final total = assets;
    return [
      for (final component in NetWorthComponent.values)
        if (amounts[component]!.isPositive)
          NetWorthPart(
            component: component,
            amount: amounts[component]!,
            share: amounts[component]!.cents / total.cents,
          ),
    ];
  }

  /// A fotografia de [month]. Ativos negativos (todas as contas no
  /// vermelho, por exemplo) valem zero, pois o banco não aceita negativo.
  NetWorthSnapshot snapshotFor(Month month) => NetWorthSnapshot(
    month: month,
    assets: assets.isNegative ? Money.zero : assets,
    debts: debtsTotal,
  );

  Money _debtBalance(DebtType type) => Money.sum(
    debts.where((debt) => debt.type == type).map((debt) => debt.balance),
  );

  Money _possessionsOf(PossessionType type) => Money.sum(
    possessions
        .where((possession) => possession.type == type)
        .map((possession) => possession.value),
  );

  double _shareOfAssets(Money part) =>
      assets.isPositive ? part.cents / assets.cents : 0;
}
