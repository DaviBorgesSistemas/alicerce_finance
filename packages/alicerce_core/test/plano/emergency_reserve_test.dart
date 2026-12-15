import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';
import 'plano_fixtures.dart';

void main() {
  const dizimo = CategoryGroup(
    id: 'g-dizimo',
    code: 'dizimo',
    name: 'Dízimo e ofertas',
    kind: CategoryGroupKind.expense,
    colorHex: '#7b5ea7',
  );
  const naoObrigatorias = CategoryGroup(
    id: 'g-naoobrig',
    code: 'naoobrig',
    name: 'Despesas não obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#df7f35',
  );
  const criadaPelaFamilia = CategoryGroup(
    id: 'g-familia',
    name: 'Despesas da reforma',
    kind: CategoryGroupKind.expense,
    colorHex: '#3772bd',
  );
  const ofertas = Category(id: 'c-dizimo', name: 'Dízimo', group: dizimo);
  const restaurantes = Category(
    id: 'c-restaurantes',
    name: 'Restaurantes',
    group: naoObrigatorias,
  );
  const reforma = Category(
    id: 'c-reforma',
    name: 'Reforma',
    group: criadaPelaFamilia,
  );
  final categories = [
    salario,
    mercado,
    alimentacao,
    ofertas,
    restaurantes,
    reforma,
    tesouro,
    fatura,
  ];

  test('custo essencial soma as médias de obrigatórias e dízimo', () {
    final summary = PlanSummary.of(categories, {
      mercado.id: values(150000, 120000),
      alimentacao.id: values(80000, 60000),
      ofertas.id: values(150069, 150069),
    });

    final reserve = EmergencyReserve.of(summary, months: 6);

    expect(reserve.essentialMonthlyCost, const Money.fromCents(380069));
    expect(reserve.target, const Money.fromCents(2280414));
  });

  test('renda, gastos não essenciais, investimento e neutra ficam de fora', () {
    final summary = PlanSummary.of(categories, {
      salario.id: values(1500699, 1500699),
      mercado.id: values(150000, 120000),
      restaurantes.id: values(60000, 40000),
      reforma.id: values(200000, 200000),
      tesouro.id: values(100000, 100000),
      fatura.id: values(320000, 320000),
    });

    final reserve = EmergencyReserve.of(summary, months: 6);

    expect(reserve.essentialMonthlyCost, const Money.fromCents(150000));
  });

  test('usa as médias, não as metas (o estilo de vida de hoje)', () {
    final summary = PlanSummary.of(categories, {
      mercado.id: values(150000, 90000),
    });

    final reserve = EmergencyReserve.of(summary, months: 12);

    expect(reserve.target, const Money.fromCents(1800000));
  });

  test('sem médias essenciais, a reserva fica zerada e sem custos', () {
    final summary = PlanSummary.of(categories, {
      restaurantes.id: values(60000, 40000),
    });

    final reserve = EmergencyReserve.of(summary, months: 6);

    expect(reserve.hasEssentialCosts, isFalse);
    expect(reserve.target, Money.zero);
  });

  group('número de meses', () {
    test('aceita de 1 a 36', () {
      expect(EmergencyReserve.monthsProblem(1), isNull);
      expect(EmergencyReserve.monthsProblem(6), isNull);
      expect(EmergencyReserve.monthsProblem(36), isNull);
    });

    test('recusa vazio, zero e mais de 36, com mensagem para a tela', () {
      expect(EmergencyReserve.monthsProblem(null), 'Informe quantos meses.');
      expect(EmergencyReserve.monthsProblem(0), 'Use de 1 a 36 meses.');
      expect(EmergencyReserve.monthsProblem(37), 'Use de 1 a 36 meses.');
    });
  });
}
