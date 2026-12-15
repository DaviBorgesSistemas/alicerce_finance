import 'package:alicerce_core/alicerce_core.dart';

/// O quanto a família tem investido numa instituição (conta) e quando o
/// saldo de algum ativo dela foi atualizado pela última vez (PAT-01).
final class InstitutionHolding {
  const InstitutionHolding({
    required this.account,
    required this.total,
    required this.updatedAt,
  });

  final Account account;
  final Money total;
  final DateTime updatedAt;
}

/// Soma os ativos por instituição, do maior para o menor total (a conta
/// desempata pelo nome). Instituição sem investimento ou sem saldo fica de
/// fora; ativo de conta que já não existe também.
List<InstitutionHolding> holdingsByInstitution({
  required List<Account> accounts,
  required List<Investment> investments,
}) {
  final holdings = <InstitutionHolding>[];
  for (final account in accounts) {
    final own = investments.where((item) => item.accountId == account.id);
    final total = Money.sum(own.map((item) => item.balance));
    if (!total.isPositive) continue;
    holdings.add(
      InstitutionHolding(
        account: account,
        total: total,
        updatedAt: own
            .map((item) => item.balanceUpdatedAt)
            .reduce((a, b) => a.isAfter(b) ? a : b),
      ),
    );
  }
  return holdings..sort((a, b) {
    final byTotal = b.total.compareTo(a.total);
    return byTotal != 0
        ? byTotal
        : a.account.displayName.compareTo(b.account.displayName);
  });
}
