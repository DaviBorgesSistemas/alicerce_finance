import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/state/when_all_loaded.dart';
import 'people_provider.dart';

/// Como a família é chamada, atualizado quando o Perfil troca o nome.
final householdNameProvider = StreamProvider<String>(
  (ref) => ref.watch(householdRepositoryProvider).watchName(),
);

/// A renda por mês e por titular de um período (só categorias de entrada).
final personMonthIncomesProvider =
    StreamProvider.family<List<PersonMonthIncome>, ReportPeriod>(
      (ref, period) => ref
          .watch(reportRepositoryProvider)
          .watchIncomeByPerson(from: period.first, to: period.last),
    );

/// A renda média de cada titular nos meses fechados de [range] (os
/// [ReportRange.closedMonthCount] antes do mês de hoje). O Perfil usa 3
/// meses, como o "Recalcular médias" do Plano; Relatórios usa o período
/// escolhido.
final personIncomeReportProvider =
    Provider.family<AsyncValue<PersonIncomeReport>, ReportRange>((ref, range) {
      final period = ReportPeriod(
        currentMonth: Month.of(ref.watch(clockProvider)()),
        range: range,
      );
      final totals = ref.watch(personMonthIncomesProvider(period));
      final people = ref.watch(peopleProvider);
      return whenAllLoaded(
        [totals, people],
        () => PersonIncomeReport.build(
          closedMonths: [
            for (final month in period.months)
              if (month != period.currentMonth) month,
          ],
          totals: totals.requireValue,
          holders: people.requireValue,
        ),
      );
    });
