import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

final today = DateTime(2026, 12, 15);

Project projectDueOn(
  DateTime targetDate, {
  int targetCents = 1200000,
  int allocatedCents = 300000,
  bool isActive = true,
  ProjectPriority priority = ProjectPriority.essential,
}) => Project(
  id: 'p-${targetDate.toIso8601String()}',
  name: 'Projeto',
  targetDate: targetDate,
  priority: priority,
  target: Money.fromCents(targetCents),
  allocated: Money.fromCents(allocatedCents),
  isActive: isActive,
);

void main() {
  group('ProjectDraft', () {
    test(
      'um projeto com nome e valores pode ser salvo, sem espaços sobrando',
      () {
        final draft = ProjectDraft(
          name: ' Troca do carro ',
          targetDate: DateTime(2027, 3, 10, 18, 30),
          target: const Money.fromCents(4500000),
        );

        expect(draft.isValid, isTrue);
        expect(draft.name, 'Troca do carro');
        expect(draft.targetDate, DateTime(2027, 3, 10));
      },
    );

    test('sem nome ou com valor negativo não salva', () {
      final draft = ProjectDraft(
        name: '  ',
        targetDate: today,
        target: const Money.fromCents(-1),
        allocated: const Money.fromCents(-1),
      );

      expect(draft.problems().keys, {
        ProjectField.name,
        ProjectField.target,
        ProjectField.allocated,
      });
    });

    test('prioridade desconhecida gravada vale essencial', () {
      expect(ProjectPriority.fromCode('sonho'), ProjectPriority.dream);
      expect(ProjectPriority.fromCode('luxo'), ProjectPriority.essential);
    });
  });

  group('prazo', () {
    test('conta só ano e mês: este mês é 0 e o mês passado é -1', () {
      expect(projectDueOn(DateTime(2026, 12, 1)).monthsUntilTarget(today), 0);
      expect(projectDueOn(DateTime(2027, 3, 1)).monthsUntilTarget(today), 3);
      expect(projectDueOn(DateTime(2026, 11, 30)).monthsUntilTarget(today), -1);
    });

    test('24 meses ainda é curto prazo, 25 já é médio', () {
      final inTwoYears = projectDueOn(DateTime(2028, 12, 31));
      final justOver = projectDueOn(DateTime(2029, 1, 1));

      expect(inTwoYears.horizonAt(today), ProjectHorizon.shortTerm);
      expect(justOver.horizonAt(today), ProjectHorizon.mediumTerm);
    });

    test('48 meses ainda é médio prazo, 49 já é longo', () {
      expect(
        projectDueOn(DateTime(2030, 12, 1)).horizonAt(today),
        ProjectHorizon.mediumTerm,
      );
      expect(
        projectDueOn(DateTime(2031, 1, 1)).horizonAt(today),
        ProjectHorizon.longTerm,
      );
    });

    test(
      'projeto com a data no passado não tem prazo nem conta nos totais',
      () {
        final past = projectDueOn(DateTime(2026, 11, 30));

        expect(past.isPast(today), isTrue);
        expect(past.horizonAt(today), isNull);
        expect(past.countsToward(today), isFalse);
      },
    );
  });

  group('quanto guardar por mês', () {
    test('divide o que falta pelos meses até a data', () {
      // Faltam R$ 9.000,00 em 3 meses.
      final project = projectDueOn(DateTime(2027, 3, 1));

      expect(project.monthlySavingNeeded(today), const Money.fromCents(300000));
    });

    test('no mês da data o que falta vence de uma vez', () {
      final project = projectDueOn(DateTime(2026, 12, 20));

      expect(project.monthlySavingNeeded(today), const Money.fromCents(900000));
    });

    test('projeto já completo ou vencido não pede nada', () {
      final complete = projectDueOn(
        DateTime(2027, 3, 1),
        allocatedCents: 1500000,
      );
      final past = projectDueOn(DateTime(2026, 11, 1));

      expect(complete.remaining, Money.zero);
      expect(complete.monthlySavingNeeded(today), Money.zero);
      expect(past.monthlySavingNeeded(today), Money.zero);
    });
  });

  group('resumo por prazo', () {
    test('soma só projetos ativos com a data por vir, em cada prazo', () {
      final projects = [
        projectDueOn(DateTime(2027, 3, 1)),
        projectDueOn(DateTime(2027, 12, 1), targetCents: 600000),
        projectDueOn(DateTime(2028, 6, 1), isActive: false),
        projectDueOn(DateTime(2026, 10, 1)),
        projectDueOn(DateTime(2031, 6, 1), targetCents: 5000000),
      ];

      final summaries = summarizeProjectsByHorizon(projects, today);

      final shortTerm = summaries[0];
      expect(shortTerm.horizon, ProjectHorizon.shortTerm);
      expect(shortTerm.projectCount, 2);
      expect(shortTerm.target, const Money.fromCents(1800000));
      expect(shortTerm.allocated, const Money.fromCents(600000));
      // R$ 9.000,00 em 3 meses + R$ 3.000,00 em 12 meses.
      expect(shortTerm.monthlySaving, const Money.fromCents(325000));
      expect(summaries[1].projectCount, 0);
      expect(summaries[2].target, const Money.fromCents(5000000));
    });

    test('sem projetos devolve os três prazos zerados', () {
      final summaries = summarizeProjectsByHorizon(const [], today);

      expect(
        summaries.map((summary) => summary.horizon),
        ProjectHorizon.values,
      );
      expect(summaries.every((summary) => summary.target.isZero), isTrue);
    });
  });

  group('visão por prioridade', () {
    test(
      'agrupa em essencial, desejo e sonho, pela data, e soma só os ativos',
      () {
        final projects = [
          projectDueOn(DateTime(2028, 1, 1), targetCents: 100000),
          projectDueOn(DateTime(2027, 1, 1), targetCents: 200000),
          projectDueOn(
            DateTime(2027, 6, 1),
            targetCents: 400000,
            isActive: false,
          ),
          projectDueOn(
            DateTime(2027, 2, 1),
            targetCents: 800000,
            priority: ProjectPriority.dream,
          ),
        ];

        final columns = groupProjectsByPriority(projects);

        expect(
          columns.map((column) => column.priority),
          ProjectPriority.values,
        );
        final essential = columns[0];
        expect(essential.projects.map((project) => project.targetDate.year), [
          2027,
          2027,
          2028,
        ]);
        expect(essential.activeCount, 2);
        expect(essential.activeTarget, const Money.fromCents(300000));
        expect(columns[1].projects, isEmpty);
        expect(columns[2].activeTarget, const Money.fromCents(800000));
      },
    );
  });
}
