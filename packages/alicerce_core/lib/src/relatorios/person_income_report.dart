import '../familia/person.dart';
import '../shared/money.dart';
import '../shared/month.dart';
import 'person_month_income.dart';

/// A renda de cada titular num período: "Renda 1" e "Renda 2" da planilha,
/// separadas pelo titular do lançamento (ADR 0010).
///
/// A média conta só os meses **fechados** em que a família teve renda (como
/// o fluxo de caixa), para um mês pela metade ou sem salário não puxar a
/// média de ninguém para baixo. Renda sem titular aparece numa linha à
/// parte ([unassigned]).
final class PersonIncomeReport {
  const PersonIncomeReport._({
    required this.holders,
    required this.unassigned,
    required this.countedMonths,
  });

  /// [closedMonths] são os meses fechados do período; [holders], os titulares
  /// na ordem do cadastro. Dependentes não entram: a renda é dos adultos.
  factory PersonIncomeReport.build({
    required Iterable<Month> closedMonths,
    required Iterable<PersonMonthIncome> totals,
    required Iterable<Person> holders,
  }) {
    final closed = closedMonths.toSet();
    final closedTotals = [
      for (final total in totals)
        if (closed.contains(total.month)) total,
    ];
    final monthsWithIncome = {
      for (final total in closedTotals)
        if (total.income.isPositive) total.month,
    };
    final countedMonths = monthsWithIncome.length;

    PersonAverageIncome? averageOf(Person? person) {
      final personId = person?.id;
      final income = Money.sum([
        for (final total in closedTotals)
          if (total.personId == personId &&
              monthsWithIncome.contains(total.month))
            total.income,
      ]);
      if (person == null && income.isZero) return null;
      return PersonAverageIncome(
        person: person,
        average: countedMonths == 0
            ? Money.zero
            : income.dividedBy(countedMonths),
        total: income,
      );
    }

    return PersonIncomeReport._(
      holders: [
        for (final holder in holders)
          if (holder.isHolder) averageOf(holder)!,
      ],
      unassigned: averageOf(null),
      countedMonths: countedMonths,
    );
  }

  /// Uma linha por titular, na ordem do cadastro, mesmo sem renda.
  final List<PersonAverageIncome> holders;

  /// Renda de lançamentos sem titular; `null` se não houve.
  final PersonAverageIncome? unassigned;

  /// Quantos meses fechados com renda entraram nas médias.
  final int countedMonths;

  /// Soma das médias de todas as linhas.
  Money get totalAverage =>
      Money.sum([for (final row in holders) row.average, ?unassigned?.average]);

  /// Nenhum mês fechado teve renda: não há média a mostrar.
  bool get hasNoIncome => countedMonths == 0;

  /// Parte da renda média da família que vem de [row] (0,6 = 60%); `null`
  /// sem renda.
  double? shareOf(PersonAverageIncome row) {
    final total = totalAverage;
    return total.isPositive ? row.average.cents / total.cents : null;
  }
}

/// A renda média de um titular, ou de ninguém ([person] nulo =
/// lançamentos sem titular).
final class PersonAverageIncome {
  const PersonAverageIncome({
    required this.person,
    required this.average,
    required this.total,
  });

  final Person? person;

  /// Média por mês fechado com renda.
  final Money average;

  /// Soma dos meses fechados do período.
  final Money total;
}
