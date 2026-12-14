import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  // Fecha dia 5, vence dia 15; limite de R$ 10.000,00.
  final card = CreditCard(
    id: 'cartao-platinum',
    name: 'Nubank Platinum',
    lastFourDigits: '7772',
    limit: const Money.fromCents(1000000),
    billingDays: BillingDays(closingDay: 5, dueDay: 15),
    colorHex: '#820ad1',
  );
  // Hoje é 10/12/2026: a fatura aberta é a de janeiro (fecha 05/01).
  final today = DateTime(2026, 12, 10);

  StatementTotals totals(Month month, int charged, {int paid = 0}) =>
      StatementTotals(
        cardId: card.id,
        month: month,
        charged: Money.fromCents(charged),
        paid: Money.fromCents(paid),
      );

  CardUsage usage(List<StatementTotals> all) =>
      CardUsage(card: card, totals: all, today: today);

  test('a fatura aberta é a que recebe as compras de hoje', () {
    final result = usage([
      totals(Month(2026, 12), 80000), // fechou em 05/12
      totals(Month(2027, 1), 120000),
    ]);

    expect(result.openStatement.cycle.month, Month(2027, 1));
    expect(result.openStatement.charged, const Money.fromCents(120000));
  });

  test('sem compras a fatura aberta vem vazia', () {
    final result = usage([]);

    expect(result.openStatement.cycle.month, Month(2027, 1));
    expect(result.openStatement.charged, Money.zero);
    expect(result.used, Money.zero);
  });

  test('a fatura fechada e não paga espera o pagamento', () {
    final result = usage([
      totals(Month(2026, 12), 80000, paid: 30000),
      totals(Month(2027, 1), 120000),
    ]);

    expect(result.statementsToPay, hasLength(1));
    expect(
      result.statementsToPay.single.remaining,
      const Money.fromCents(50000),
    );
  });

  test('fatura fechada já paga não aparece para pagar', () {
    final result = usage([totals(Month(2026, 12), 80000, paid: 80000)]);

    expect(result.statementsToPay, isEmpty);
  });

  test('o limite usado soma o que falta pagar em todas as faturas', () {
    final result = usage([
      totals(Month(2026, 12), 80000, paid: 30000),
      totals(Month(2027, 1), 120000),
      totals(Month(2027, 2), 45000), // parcelas futuras
    ]);

    expect(result.used, const Money.fromCents(215000));
    expect(result.available, const Money.fromCents(785000));
    expect(result.usedPercent, 22);
  });

  test('só entram as faturas do próprio cartão', () {
    final other = StatementTotals(
      cardId: 'outro-cartao',
      month: Month(2027, 1),
      charged: const Money.fromCents(999999),
      paid: Money.zero,
    );

    expect(usage([other]).used, Money.zero);
  });

  group('nível de uso do limite', () {
    LimitUsageLevel levelFor(int usedCents) =>
        usage([totals(Month(2027, 1), usedCents)]).level;

    test('50% exatos ainda é normal', () {
      expect(levelFor(500000), LimitUsageLevel.normal);
    });

    test('acima de 50% pede atenção', () {
      expect(levelFor(500001), LimitUsageLevel.attention);
    });

    test('acima de 80% é crítico', () {
      expect(levelFor(800001), LimitUsageLevel.critical);
    });
  });
}
