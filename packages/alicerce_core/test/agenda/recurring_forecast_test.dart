import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

import '../lancamentos/fixtures.dart';

void main() {
  final december = Month(2026, 12);

  Transaction internet(
    String id, {
    required DateTime date,
    int cents = -9990,
    PaymentMeans means = nubank,
  }) => transaction(
    id,
    cents: cents,
    date: date,
    categoryId: mercado.id,
    merchant: 'Vivo Fibra',
    description: 'Internet',
    means: means,
  );

  List<ExpectedTransaction> forecast({
    List<Transaction> twoMonthsBefore = const [],
    List<Transaction> monthBefore = const [],
    List<Transaction> sameMonth = const [],
    Month? month,
  }) => forecastRecurring(
    month: month ?? december,
    twoMonthsBefore: twoMonthsBefore,
    monthBefore: monthBefore,
    sameMonth: sameMonth,
    categoriesById: categoriesById,
  );

  test('o que se repetiu nos dois meses anteriores é previsto no mês', () {
    final expected = forecast(
      twoMonthsBefore: [internet('out', date: DateTime(2026, 10, 10))],
      monthBefore: [internet('nov', date: DateTime(2026, 11, 12))],
    );

    final only = expected.single;
    expect(only.date, DateTime(2026, 12, 12));
    expect(only.amount, const Money.fromCents(-9990));
    expect(only.basedOn.id, 'nov');
  });

  test('o valor previsto é a média das duas ocorrências', () {
    final expected = forecast(
      twoMonthsBefore: [
        internet('out', date: DateTime(2026, 10, 10), cents: -9990),
      ],
      monthBefore: [
        internet('nov', date: DateTime(2026, 11, 10), cents: -10990),
      ],
    );

    expect(expected.single.amount, const Money.fromCents(-10490));
  });

  test('meio centavo na média arredonda para longe do zero', () {
    final expected = forecast(
      twoMonthsBefore: [
        internet('out', date: DateTime(2026, 10, 10), cents: -1000),
      ],
      monthBefore: [
        internet('nov', date: DateTime(2026, 11, 10), cents: -1001),
      ],
    );

    expect(expected.single.amount, const Money.fromCents(-1001));
  });

  test('o que já apareceu no mês não é previsto de novo', () {
    final expected = forecast(
      twoMonthsBefore: [internet('out', date: DateTime(2026, 10, 10))],
      monthBefore: [internet('nov', date: DateTime(2026, 11, 10))],
      sameMonth: [internet('dez', date: DateTime(2026, 12, 3), cents: -12000)],
    );

    expect(expected, isEmpty);
  });

  test('o que só aconteceu no mês anterior não é previsto', () {
    final expected = forecast(
      monthBefore: [internet('nov', date: DateTime(2026, 11, 10))],
    );

    expect(expected, isEmpty);
  });

  test('a mesma compra noutra conta não conta como repetição', () {
    final expected = forecast(
      twoMonthsBefore: [
        internet('out', date: DateTime(2026, 10, 10), means: platinum),
      ],
      monthBefore: [internet('nov', date: DateTime(2026, 11, 10))],
    );

    expect(expected, isEmpty);
  });

  test('maiúsculas e acentos não diferenciam o estabelecimento', () {
    final expected = forecast(
      twoMonthsBefore: [
        transaction(
          'out',
          cents: -15000,
          date: DateTime(2026, 10, 5),
          merchant: 'Padaria São João',
        ),
      ],
      monthBefore: [
        transaction(
          'nov',
          cents: -15000,
          date: DateTime(2026, 11, 5),
          merchant: 'PADARIA SAO JOAO',
        ),
      ],
    );

    expect(expected, hasLength(1));
  });

  test('duas compras iguais no mês anterior viram um previsto só', () {
    final expected = forecast(
      twoMonthsBefore: [internet('out', date: DateTime(2026, 10, 10))],
      monthBefore: [
        internet('nov-1', date: DateTime(2026, 11, 10)),
        internet('nov-2', date: DateTime(2026, 11, 20)),
      ],
    );

    expect(expected.single.basedOn.id, 'nov-1');
  });

  test('em mês curto o dia 31 cai no último dia', () {
    final expected = forecast(
      month: Month(2027, 2),
      twoMonthsBefore: [internet('dez', date: DateTime(2026, 12, 31))],
      monthBefore: [internet('jan', date: DateTime(2027, 1, 31))],
    );

    expect(expected.single.date, DateTime(2027, 2, 28));
  });

  test('transferências, PIX genérico e classificação neutra ficam de fora', () {
    Transaction pair(String id, DateTime date) => transaction(
      id,
      cents: -50000,
      date: date,
      description: 'Transferência',
      transferId: 'transf-$id',
    );
    Transaction pix(String id, DateTime date) =>
        transaction(id, cents: -3000, date: date, description: 'PIX enviado');
    Transaction statementPayment(String id, DateTime date) => transaction(
      id,
      cents: -80000,
      date: date,
      categoryId: fatura.id,
      description: 'Fatura do cartão',
    );

    final expected = forecast(
      twoMonthsBefore: [
        pair('a', DateTime(2026, 10, 1)),
        pix('b', DateTime(2026, 10, 2)),
        statementPayment('c', DateTime(2026, 10, 3)),
      ],
      monthBefore: [
        pair('d', DateTime(2026, 11, 1)),
        pix('e', DateTime(2026, 11, 2)),
        statementPayment('f', DateTime(2026, 11, 3)),
      ],
    );

    expect(expected, isEmpty);
  });

  test('parcelas não são previstas: as próximas já estão lançadas', () {
    Transaction installment(String id, DateTime date, int number) =>
        Transaction(
          id: id,
          date: date,
          amount: const Money.fromCents(-25000),
          means: platinum,
          merchant: 'Loja de Móveis',
          installment: Installment(seriesId: 's', number: number, total: 10),
        );

    final expected = forecast(
      twoMonthsBefore: [installment('p1', DateTime(2026, 10, 8), 1)],
      monthBefore: [installment('p2', DateTime(2026, 11, 8), 2)],
    );

    expect(expected, isEmpty);
  });

  test(
    'o rascunho do previsto traz os dados da ocorrência e o valor médio',
    () {
      final expected = forecast(
        twoMonthsBefore: [
          internet('out', date: DateTime(2026, 10, 10), cents: -9990),
        ],
        monthBefore: [
          internet('nov', date: DateTime(2026, 11, 10), cents: -10990),
        ],
      ).single;

      final draft = expected.toDraft();
      expect(draft.direction, TransactionDirection.expense);
      expect(draft.amount, const Money.fromCents(10490));
      expect(draft.date, DateTime(2026, 12, 10));
      expect(draft.means, nubank);
      expect(draft.categoryId, mercado.id);
      expect(draft.merchant, 'Vivo Fibra');
      expect(draft.isValid, isTrue);
    },
  );

  test('renda prevista vira rascunho de entrada', () {
    Transaction salary(String id, DateTime date) => transaction(
      id,
      cents: 850000,
      date: date,
      categoryId: salario.id,
      description: 'Salário',
    );

    final expected = forecast(
      twoMonthsBefore: [salary('out', DateTime(2026, 10, 5))],
      monthBefore: [salary('nov', DateTime(2026, 11, 5))],
    ).single;

    expect(expected.isIncome, isTrue);
    expect(expected.toDraft().direction, TransactionDirection.income);
  });
}
