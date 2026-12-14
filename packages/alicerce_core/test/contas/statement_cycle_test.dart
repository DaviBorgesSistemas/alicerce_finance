import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  group('mês da fatura de uma compra', () {
    const fechaDia5VenceDia15 = BillingDays(closingDay: 5, dueDay: 15);
    const fechaDia25VenceDia5 = BillingDays(closingDay: 25, dueDay: 5);

    test('compra antes do fechamento entra na fatura que fecha no mês', () {
      final month = fechaDia5VenceDia15.statementMonthOf(DateTime(2026, 12, 3));

      expect(month, Month(2026, 12));
    });

    test('compra no dia do fechamento ainda entra na fatura que fecha', () {
      final month = fechaDia5VenceDia15.statementMonthOf(DateTime(2026, 12, 5));

      expect(month, Month(2026, 12));
    });

    test('compra depois do fechamento entra na fatura do mês seguinte', () {
      final month = fechaDia5VenceDia15.statementMonthOf(DateTime(2026, 12, 6));

      expect(month, Month(2027, 1));
    });

    test('vencimento antes do fechamento: a fatura vence no mês seguinte', () {
      final month = fechaDia25VenceDia5.statementMonthOf(
        DateTime(2026, 12, 13),
      );

      expect(month, Month(2027, 1));
    });

    test('a hora da compra não muda a fatura', () {
      final month = fechaDia5VenceDia15.statementMonthOf(
        DateTime(2026, 12, 5, 23, 59),
      );

      expect(month, Month(2026, 12));
    });

    test('fechamento dia 31 em fevereiro cai no último dia do mês', () {
      const fechaDia31VenceDia10 = BillingDays(closingDay: 31, dueDay: 10);

      expect(
        fechaDia31VenceDia10.statementMonthOf(DateTime(2027, 2, 28)),
        Month(2027, 3),
      );
      expect(
        fechaDia31VenceDia10.statementMonthOf(DateTime(2027, 3, 1)),
        Month(2027, 4),
      );
    });
  });

  group('ciclo de uma fatura', () {
    test('compras do dia seguinte ao fechamento anterior até o fechamento', () {
      const billing = BillingDays(closingDay: 5, dueDay: 15);

      final cycle = billing.cycleOf(Month(2027, 1));

      expect(cycle.firstPurchaseDay, DateTime(2026, 12, 6));
      expect(cycle.closingDate, DateTime(2027, 1, 5));
      expect(cycle.dueDate, DateTime(2027, 1, 15));
    });

    test('fatura que fecha num mês e vence no seguinte', () {
      const billing = BillingDays(closingDay: 25, dueDay: 5);

      final cycle = billing.cycleOf(Month(2027, 1));

      expect(cycle.firstPurchaseDay, DateTime(2026, 11, 26));
      expect(cycle.closingDate, DateTime(2026, 12, 25));
      expect(cycle.dueDate, DateTime(2027, 1, 5));
    });

    test('fechamento dia 31: o ciclo de março começa em 1º de março', () {
      const billing = BillingDays(closingDay: 31, dueDay: 31);

      final cycle = billing.cycleOf(Month(2027, 4));

      expect(cycle.firstPurchaseDay, DateTime(2027, 3, 1));
      expect(cycle.closingDate, DateTime(2027, 3, 31));
      expect(cycle.dueDate, DateTime(2027, 4, 30));
    });

    test('o ciclo que contém a compra é o da fatura em que ela entra', () {
      const billing = BillingDays(closingDay: 5, dueDay: 15);

      final cycle = billing.cycleContaining(DateTime(2026, 12, 13));

      expect(cycle.month, Month(2027, 1));
      expect(cycle, billing.cycleOf(Month(2027, 1)));
    });
  });
}
