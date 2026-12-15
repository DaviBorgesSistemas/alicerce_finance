import '../shared/money.dart';
import 'asset_category.dart';
import 'asset_class.dart';
import 'investment_goal.dart';
import 'liquidity.dart';

/// O que a família preenche ao cadastrar ou editar um ativo, já limpo
/// (sem espaços sobrando).
final class InvestmentDraft {
  InvestmentDraft({
    required this.accountId,
    required String product,
    this.assetClass = AssetClass.cdb,
    this.category = AssetCategory.fixedIncome,
    this.liquidity = Liquidity.daily,
    this.goal = InvestmentGoal.unallocated,
    this.balance = Money.zero,
  }) : product = product.trim();

  /// A instituição; vazio até a família escolher.
  final String? accountId;
  final String product;
  final AssetClass assetClass;
  final AssetCategory category;
  final Liquidity liquidity;
  final InvestmentGoal goal;
  final Money balance;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<InvestmentField, String> problems() => {
    if (product.isEmpty) InvestmentField.product: 'Informe o nome do produto.',
    if (accountId == null) InvestmentField.account: 'Escolha a instituição.',
    if (balance.isNegative)
      InvestmentField.balance: 'O saldo não pode ser negativo.',
  };

  bool get isValid => problems().isEmpty;
}

enum InvestmentField { product, account, balance }
