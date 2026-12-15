import 'package:alicerce_core/alicerce_core.dart';

/// Classificações e categorias de exemplo dos testes de relatórios.
const renda = CategoryGroup(
  id: 'g-renda',
  name: 'Renda',
  kind: CategoryGroupKind.income,
  colorHex: '#23864a',
);
const obrigatorias = CategoryGroup(
  id: 'g-obrig',
  name: 'Despesas obrigatórias',
  kind: CategoryGroupKind.expense,
  colorHex: '#1f6150',
);
const investimentos = CategoryGroup(
  id: 'g-invest',
  name: 'Investimentos',
  kind: CategoryGroupKind.investment,
  colorHex: '#3772bd',
);
const neutra = CategoryGroup(
  id: 'g-neutra',
  name: 'Classificação neutra',
  kind: CategoryGroupKind.neutral,
  colorHex: '#a3aba6',
);

const salario = Category(id: 'c-salario', name: 'Salário', group: renda);
const mercado = Category(id: 'c-mercado', name: 'Mercado', group: obrigatorias);
const agua = Category(id: 'c-agua', name: 'Água', group: obrigatorias);
const casa = Category(id: 'c-casa', name: 'Casa', group: obrigatorias);
const tesouro = Category(
  id: 'c-tesouro',
  name: 'Tesouro Direto',
  group: investimentos,
);
const resgate = Category(id: 'c-resgate', name: 'Resgate', group: neutra);

final categoriesById = {
  for (final category in [salario, mercado, agua, casa, tesouro, resgate])
    category.id: category,
};

/// Totais de uma categoria num mês, em centavos.
CategoryMonthTotal total(
  Month month,
  Category? category, {
  int incomeCents = 0,
  int expenseCents = 0,
}) => CategoryMonthTotal(
  month: month,
  categoryId: category?.id,
  income: Money.fromCents(incomeCents),
  expense: Money.fromCents(expenseCents),
);
