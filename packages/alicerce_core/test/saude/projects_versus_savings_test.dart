import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final today = DateTime(2026, 12, 16);

  Project project(
    String id, {
    required DateTime targetDate,
    required int targetCents,
    int allocatedCents = 0,
    bool isActive = true,
  }) => Project(
    id: id,
    name: id,
    targetDate: targetDate,
    priority: ProjectPriority.wish,
    target: Money.fromCents(targetCents),
    allocated: Money.fromCents(allocatedCents),
    isActive: isActive,
  );

  ProjectsVersusSavings compare(
    List<Project> projects, {
    required int monthlySavingsCents,
  }) => ProjectsVersusSavings.of(
    projects: projects,
    today: today,
    monthlySavings: Money.fromCents(monthlySavingsCents),
  );

  test('poupança de 72 meses cobre o que falta guardar nos projetos', () {
    final check = compare([
      project('carro', targetDate: DateTime(2028, 6, 1), targetCents: 4500000),
      project(
        'viagem',
        targetDate: DateTime(2030, 1, 1),
        targetCents: 2400000,
        allocatedCents: 400000,
      ),
    ], monthlySavingsCents: 100000);

    // 72 × R$ 1.000 = R$ 72.000 contra R$ 45.000 + R$ 20.000 = R$ 65.000.
    expect(check.projectedSavings, const Money.fromCents(7200000));
    expect(check.neededByProjects, const Money.fromCents(6500000));
    expect(check.isCovered, isTrue);
    expect(check.projectCount, 2);
  });

  test('poupança menor que o necessário não cobre', () {
    final check = compare([
      project('casa', targetDate: DateTime(2031, 1, 1), targetCents: 10000000),
    ], monthlySavingsCents: 100000);

    expect(check.isCovered, isFalse);
  });

  test('só entram projetos ativos, por vir e de até 6 anos', () {
    final check = compare([
      project(
        'desligado',
        targetDate: DateTime(2028, 1, 1),
        targetCents: 100000,
        isActive: false,
      ),
      project('vencido', targetDate: DateTime(2026, 1, 1), targetCents: 200000),
      project('longe', targetDate: DateTime(2034, 1, 1), targetCents: 400000),
      project(
        'limite',
        targetDate: DateTime(2032, 12, 20),
        targetCents: 800000,
      ),
      project(
        'depois do limite',
        targetDate: DateTime(2033, 1, 1),
        targetCents: 1600000,
      ),
    ], monthlySavingsCents: 10000);

    // "limite" cai no mês 72 (dezembro de 2032) e ainda entra.
    expect(check.projectCount, 1);
    expect(check.neededByProjects, const Money.fromCents(800000));
  });

  test('sobra negativa no plano conta como poupança zero', () {
    final check = compare([
      project('casa', targetDate: DateTime(2028, 1, 1), targetCents: 100000),
    ], monthlySavingsCents: -50000);

    expect(check.projectedSavings, Money.zero);
    expect(check.isCovered, isFalse);
  });

  test('sem projetos no prazo, ou já completos, não há o que comparar', () {
    expect(
      compare([], monthlySavingsCents: 100000).hasSomethingToCompare,
      isFalse,
    );
    expect(
      compare([
        project(
          'pago',
          targetDate: DateTime(2028, 1, 1),
          targetCents: 100000,
          allocatedCents: 100000,
        ),
      ], monthlySavingsCents: 100000).hasSomethingToCompare,
      isFalse,
    );
  });
}
