import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

const _instant = '2026-12-15T10:00:00.000Z';

void main() {
  late AppDatabase database;
  late DriftProtectionNeedRepository needs;
  late DriftInsurancePolicyRepository policies;
  late String householdId;
  late String anaId;
  late String daviId;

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
    final people = await database.select(database.people).get();
    anaId = people.firstWhere((person) => person.name == 'Ana').id;
    daviId = people.firstWhere((person) => person.name == 'Davi').id;
    needs = DriftProtectionNeedRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    policies = DriftInsurancePolicyRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  group('necessidade de cobertura', () {
    ProtectionNeed anaNeed({int educationCents = 8000000}) => ProtectionNeed(
      personId: anaId,
      education: Money.fromCents(educationCents),
      lifestyleMonthly: const Money.fromCents(600000),
      lifestyleYears: 5,
      succession: const Money.fromCents(3000000),
    );

    test('sem nada salvo, a lista vem vazia', () async {
      expect(await needs.watchAll().first, isEmpty);
    });

    test(
      'salva a necessidade do titular e devolve o que foi gravado',
      () async {
        await needs.save(anaNeed());

        final saved = (await needs.watchAll().first).single;
        expect(saved.personId, anaId);
        expect(saved.education, const Money.fromCents(8000000));
        expect(saved.lifestyleMonthly, const Money.fromCents(600000));
        expect(saved.lifestyleYears, 5);
        expect(saved.succession, const Money.fromCents(3000000));
      },
    );

    test('salvar de novo atualiza a mesma linha, sem duplicar', () async {
      await needs.save(anaNeed());
      await needs.save(anaNeed(educationCents: 9500000));

      final saved = await needs.watchAll().first;
      expect(saved, hasLength(1));
      expect(saved.single.education, const Money.fromCents(9500000));
      expect(
        await database.select(database.protectionNeeds).get(),
        hasLength(1),
      );
    });

    test('cada titular tem a sua necessidade', () async {
      await needs.save(anaNeed());
      await needs.save(ProtectionNeed(personId: daviId));

      expect(
        (await needs.watchAll().first).map((need) => need.personId),
        unorderedEquals([anaId, daviId]),
      );
    });

    test('a gravação entra na fila de sincronização', () async {
      await needs.save(anaNeed());

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => entry.entity), ['protection_needs']);
    });

    test('recusa anos de reposição acima de 60', () {
      final need = ProtectionNeed(personId: anaId, lifestyleYears: 61);

      expect(() => needs.save(need), throwsArgumentError);
    });

    test('pessoa que não existe lança StateError', () {
      expect(
        () => needs.save(const ProtectionNeed(personId: 'ninguem')),
        throwsStateError,
      );
    });

    test('o banco recusa necessidade de outro titular repetida', () async {
      await needs.save(anaNeed());

      await expectLater(
        database.customStatement(
          'INSERT INTO protection_needs (id, household_id, person_id, '
          'created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
          ['outra', householdId, anaId, _instant, _instant],
        ),
        throwsA(anything),
      );
    });
  });

  group('apólices', () {
    InsurancePolicyDraft lifePolicy({
      String? insuredPersonId,
      int coverageCents = 50000000,
      DateTime? renewalDate,
    }) => InsurancePolicyDraft(
      insurer: 'Porto',
      type: InsuranceType.life,
      coverage: Money.fromCents(coverageCents),
      premium: const Money.fromCents(18900),
      insuredPersonId: insuredPersonId ?? anaId,
      renewalDate: renewalDate,
    );

    test('cadastra a apólice e devolve o que foi gravado', () async {
      final id = await policies.create(
        lifePolicy(renewalDate: DateTime(2027, 3, 10)),
      );

      final policy = (await policies.watchAll().first).single;
      expect(policy.id, id);
      expect(policy.insurer, 'Porto');
      expect(policy.type, InsuranceType.life);
      expect(policy.coverage, const Money.fromCents(50000000));
      expect(policy.premium, const Money.fromCents(18900));
      expect(policy.insuredPersonId, anaId);
      expect(policy.renewalDate, DateTime(2027, 3, 10));
    });

    test('apólice da família toda fica sem segurado e sem renovação', () async {
      await policies.create(
        InsurancePolicyDraft(insurer: 'Azul', type: InsuranceType.home),
      );

      final policy = (await policies.watchAll().first).single;
      expect(policy.insuredPersonId, isNull);
      expect(policy.renewalDate, isNull);
    });

    test('a gravação entra na fila de sincronização', () async {
      final id = await policies.create(lifePolicy());

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
        ('insurance_policies', id),
      ]);
    });

    test('edita o capital segurado e tira a data de renovação', () async {
      final id = await policies.create(
        lifePolicy(renewalDate: DateTime(2027, 3, 10)),
      );

      await policies.update(id, lifePolicy(coverageCents: 70000000));

      final policy = (await policies.watchAll().first).single;
      expect(policy.coverage, const Money.fromCents(70000000));
      expect(policy.renewalDate, isNull);
    });

    test('recusa apólice sem seguradora', () {
      expect(
        () => policies.create(InsurancePolicyDraft(insurer: ' ')),
        throwsArgumentError,
      );
    });

    test('segurado que não existe lança StateError', () {
      expect(
        () => policies.create(lifePolicy(insuredPersonId: 'ninguem')),
        throwsStateError,
      );
    });

    test('excluir esconde a apólice e desfazer traz de volta', () async {
      final id = await policies.create(lifePolicy());

      await policies.delete(id);
      expect(await policies.watchAll().first, isEmpty);

      await policies.restore(id);
      expect(await policies.watchAll().first, hasLength(1));
    });

    test('mexer numa apólice que não existe lança StateError', () {
      expect(
        () => policies.update('nao-existe', lifePolicy()),
        throwsStateError,
      );
    });

    test('o banco recusa capital segurado negativo', () async {
      await expectLater(
        database.customStatement(
          'INSERT INTO insurance_policies (id, household_id, insurer, type, '
          'coverage_cents, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          ['x', householdId, 'Porto', 'vida', -1, _instant, _instant],
        ),
        throwsA(anything),
      );
    });
  });
}
