import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

const _instant = '2026-12-15T10:00:00.000Z';

void main() {
  late AppDatabase database;
  late DriftProjectRepository projects;
  late String householdId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    final now = DateTime.utc(2026, 12, 15, 10);
    final writer = await SyncedWriter.open(database, now: () => now);
    householdId = await createFamily(
      database: database,
      writer: writer,
      ids: const UuidV7Generator(),
      draft: FamilyDraft(householdName: 'Ana e Davi', holders: ['Ana', 'Davi']),
    );
    projects = DriftProjectRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  ProjectDraft carChange({int allocatedCents = 500000, bool isActive = true}) =>
      ProjectDraft(
        name: 'Troca do carro',
        targetDate: DateTime(2027, 6, 10),
        priority: ProjectPriority.wish,
        target: const Money.fromCents(4500000),
        allocated: Money.fromCents(allocatedCents),
        isActive: isActive,
      );

  test('cadastra o projeto e devolve o que foi gravado', () async {
    final id = await projects.create(carChange());

    final project = (await projects.watchAll().first).single;
    expect(project.id, id);
    expect(project.name, 'Troca do carro');
    expect(project.targetDate, DateTime(2027, 6, 10));
    expect(project.priority, ProjectPriority.wish);
    expect(project.target, const Money.fromCents(4500000));
    expect(project.allocated, const Money.fromCents(500000));
    expect(project.isActive, isTrue);
  });

  test('a gravação entra na fila de sincronização', () async {
    final id = await projects.create(carChange());

    final outbox = await database.select(database.syncOutbox).get();
    expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
      ('projects', id),
    ]);
  });

  test('edita o valor já alocado', () async {
    final id = await projects.create(carChange());

    await projects.update(id, carChange(allocatedCents: 900000));

    expect(
      (await projects.watchAll().first).single.allocated,
      const Money.fromCents(900000),
    );
  });

  test('desligar o projeto muda só a chave e registra na fila', () async {
    final id = await projects.create(carChange());
    await database.delete(database.syncOutbox).go();

    await projects.setActive(id, isActive: false);

    final project = (await projects.watchAll().first).single;
    expect(project.isActive, isFalse);
    expect(project.name, 'Troca do carro');
    expect(await database.select(database.syncOutbox).get(), hasLength(1));
  });

  test('desligar uma prioridade desliga só os projetos dela', () async {
    await projects.create(carChange());
    await projects.create(carChange());
    final dreamId = await projects.create(
      ProjectDraft(
        name: 'Viagem',
        targetDate: DateTime(2028, 1, 1),
        priority: ProjectPriority.dream,
        target: const Money.fromCents(2000000),
      ),
    );
    await database.delete(database.syncOutbox).go();

    await projects.setPriorityActive(ProjectPriority.wish, isActive: false);

    final all = await projects.watchAll().first;
    expect(
      all.where((project) => project.priority == ProjectPriority.wish),
      everyElement(predicate<Project>((project) => !project.isActive)),
    );
    expect(
      all.singleWhere((project) => project.id == dreamId).isActive,
      isTrue,
    );
    expect(await database.select(database.syncOutbox).get(), hasLength(2));
  });

  test('recusa projeto sem nome', () {
    final draft = ProjectDraft(name: '', targetDate: DateTime(2027, 1, 1));

    expect(() => projects.create(draft), throwsArgumentError);
  });

  test('excluir esconde o projeto e desfazer traz de volta', () async {
    final id = await projects.create(carChange());

    await projects.delete(id);
    expect(await projects.watchAll().first, isEmpty);

    await projects.restore(id);
    expect(await projects.watchAll().first, hasLength(1));
  });

  test('mexer num projeto que não existe lança StateError', () {
    expect(() => projects.update('nao-existe', carChange()), throwsStateError);
    expect(
      () => projects.setActive('nao-existe', isActive: false),
      throwsStateError,
    );
  });

  test('o banco recusa valor necessário negativo', () async {
    await expectLater(
      database.customStatement(
        'INSERT INTO projects (id, household_id, name, target_date, '
        'target_cents, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['x', householdId, 'Viagem', '2027-01-01', -1, _instant, _instant],
      ),
      throwsA(anything),
    );
  });
}
