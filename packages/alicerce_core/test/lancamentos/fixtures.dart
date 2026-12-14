import 'package:alicerce_core/alicerce_core.dart';

/// Categorias e lançamentos de exemplo, com os nomes do protótipo.

const obrigatorias = CategoryGroup(
  id: 'g-obrig',
  code: 'obrig',
  name: 'Despesas obrigatórias',
  kind: CategoryGroupKind.expense,
  colorHex: '#1f6150',
);
const renda = CategoryGroup(
  id: 'g-renda',
  code: 'renda',
  name: 'Renda',
  kind: CategoryGroupKind.income,
  colorHex: '#8cc63f',
);
const neutra = CategoryGroup(
  id: 'g-neutra',
  code: 'neutra',
  name: 'Neutra',
  kind: CategoryGroupKind.neutral,
  colorHex: '#8b918e',
);

const mercado = Category(id: 'c-mercado', name: 'Mercado', group: obrigatorias);
const alimentacao = Category(
  id: 'c-alimentacao',
  name: 'Alimentação',
  group: obrigatorias,
);
const salario = Category(id: 'c-renda', name: 'Renda', group: renda);
const fatura = Category(
  id: 'c-fatura',
  name: 'Pagamento de fatura',
  group: neutra,
);

final categoriesById = {
  for (final category in [mercado, alimentacao, salario, fatura])
    category.id: category,
};

const nubank = AccountMeans('conta-nubank');
const platinum = CardMeans('cartao-platinum');

Transaction transaction(
  String id, {
  required int cents,
  DateTime? date,
  String? categoryId,
  String merchant = '',
  String description = '',
  PaymentMeans means = nubank,
  List<String> tags = const [],
  String? transferId,
}) => Transaction(
  id: id,
  date: date ?? DateTime(2026, 12, 5),
  amount: Money.fromCents(cents),
  means: means,
  categoryId: categoryId,
  merchant: merchant,
  description: description,
  tags: tags,
  transferId: transferId,
);
