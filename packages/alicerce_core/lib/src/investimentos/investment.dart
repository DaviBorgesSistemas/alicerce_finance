import '../shared/money.dart';
import 'asset_category.dart';
import 'asset_class.dart';
import 'investment_draft.dart';
import 'investment_goal.dart';
import 'liquidity.dart';

/// Um ativo da carteira: um produto numa instituição, com o saldo
/// informado pela família e o objetivo a que serve.
final class Investment {
  const Investment({
    required this.id,
    required this.accountId,
    required this.product,
    required this.assetClass,
    required this.category,
    required this.liquidity,
    required this.goal,
    required this.balance,
    required this.balanceUpdatedAt,
  });

  final String id;

  /// A conta que guarda o ativo: a instituição (corretora, banco).
  final String accountId;

  /// "Tesouro Selic 2031".
  final String product;
  final AssetClass assetClass;
  final AssetCategory category;
  final Liquidity liquidity;
  final InvestmentGoal goal;
  final Money balance;
  final DateTime balanceUpdatedAt;

  /// Os dados editáveis, para abrir o formulário de edição.
  InvestmentDraft toDraft() => InvestmentDraft(
    accountId: accountId,
    product: product,
    assetClass: assetClass,
    category: category,
    liquidity: liquidity,
    goal: goal,
    balance: balance,
  );
}
