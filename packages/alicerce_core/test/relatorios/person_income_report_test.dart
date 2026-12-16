import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final october = Month(2026, 10);
  final november = Month(2026, 11);
  final closedMonths = [october, november];

  const ana = Person(id: 'p-ana', name: 'Ana', kind: PersonKind.holder);
  const davi = Person(id: 'p-davi', name: 'Davi', kind: PersonKind.holder);
  const elisa = Person(
    id: 'p-elisa',
    name: 'Elisa',
    kind: PersonKind.dependent,
  );

  PersonMonthIncome income(Month month, Person? person, int cents) =>
      PersonMonthIncome(
        month: month,
        personId: person?.id,
        income: Money.fromCents(cents),
      );

  PersonIncomeReport buildReport(List<PersonMonthIncome> totals) =>
      PersonIncomeReport.build(
        closedMonths: closedMonths,
        totals: totals,
        holders: [ana, davi, elisa],
      );

  test('a média de cada titular divide pelos meses fechados com renda', () {
    final report = buildReport([
      income(october, ana, 1000000),
      income(november, ana, 1100000),
      income(october, davi, 200000),
    ]);

    final [anaRow, daviRow] = report.holders;
    expect(anaRow.person, ana);
    expect(anaRow.average, const Money.fromCents(1050000));
    expect(anaRow.total, const Money.fromCents(2100000));
    // Davi não recebeu em novembro, mas o mês conta: a renda é da família.
    expect(daviRow.average, const Money.fromCents(100000));
    expect(report.countedMonths, 2);
  });

  test('dependentes não entram na lista', () {
    final report = buildReport([income(october, ana, 1000000)]);

    expect(report.holders.map((row) => row.person), [ana, davi]);
  });

  test('titular sem renda aparece com média zero', () {
    final report = buildReport([income(october, ana, 1000000)]);

    expect(report.holders.last.person, davi);
    expect(report.holders.last.average, Money.zero);
  });

  test('mês em andamento e meses fora do período ficam de fora', () {
    final report = buildReport([
      income(october, ana, 1000000),
      income(Month(2026, 12), ana, 9000000),
      income(Month(2026, 9), ana, 9000000),
    ]);

    expect(report.holders.first.average, const Money.fromCents(1000000));
    expect(report.countedMonths, 1);
  });

  test('renda sem titular vai para uma linha à parte', () {
    final report = buildReport([
      income(october, ana, 800000),
      income(october, null, 200000),
    ]);

    expect(report.unassigned?.average, const Money.fromCents(200000));
    expect(report.totalAverage, const Money.fromCents(1000000));
  });

  test('sem renda sem titular, a linha à parte não existe', () {
    final report = buildReport([income(october, ana, 800000)]);

    expect(report.unassigned, isNull);
  });

  test('a parte de cada um é a fatia da renda média da família', () {
    final report = buildReport([
      income(october, ana, 750000),
      income(october, davi, 250000),
    ]);

    expect(report.shareOf(report.holders.first), 0.75);
    expect(report.shareOf(report.holders.last), 0.25);
  });

  test('sem renda nos meses fechados não há média nem parte', () {
    final report = buildReport(const []);

    expect(report.hasNoIncome, isTrue);
    expect(report.shareOf(report.holders.first), isNull);
  });

  test('a média arredonda para o centavo mais próximo', () {
    final report = buildReport([
      income(october, ana, 100000),
      income(november, ana, 100001),
    ]);

    // 200.001 centavos em 2 meses = 100.000,5 → arredonda para longe do zero.
    expect(report.holders.first.average, const Money.fromCents(100001));
  });
}
