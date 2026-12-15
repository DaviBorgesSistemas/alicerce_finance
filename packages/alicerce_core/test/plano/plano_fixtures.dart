import 'package:alicerce_core/alicerce_core.dart';

/// Exemplos do plano, somados aos de `../lancamentos/fixtures.dart`.

const investimentos = CategoryGroup(
  id: 'g-invest',
  code: 'invest',
  name: 'Investimentos',
  kind: CategoryGroupKind.investment,
  colorHex: '#3772bd',
);

const tesouro = Category(
  id: 'c-tesouro',
  name: 'Tesouro Direto',
  group: investimentos,
);

BudgetValues values(int averageCents, int goalCents) => BudgetValues(
  average: Money.fromCents(averageCents),
  goal: Money.fromCents(goalCents),
);
