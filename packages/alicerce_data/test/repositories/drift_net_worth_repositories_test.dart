import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

const _instant = '2026-12-15T10:00:00.000Z';

void main() {
  late AppDatabase database;
  late DriftPossessionRepository possessions;
  late DriftDebtRepository debts;
  late DriftNetWorthSnapshotRepository snapshots;
  late String householdId;
  late String anaId;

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
    anaId = (await database.select(database.people).get())
        .firstWhere((person) => person.name == 'Ana')
        .id;
    possessions = DriftPossessionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    debts = DriftDebtRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    snapshots = DriftNetWorthSnapshotRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await database.delete(database.syncOutbox).go();
  });

  tearDown(() => database.close());

  group('bens', () {
    PossessionDraft apartment({int valueCents = 30000000}) => PossessionDraft(
      name: 'Apartamento',
      type: PossessionType.realEstate,
      value: Money.fromCents(valueCents),
      ownerPersonId: anaId,
    );

    test('cadastra o bem e devolve o que foi gravado', () async {
      final id = await possessions.create(apartment());

      final possession = (await possessions.watchAll().first).single;
      expect(possession.id, id);
      expect(possession.type, PossessionType.realEstate);
      expect(possession.name, 'Apartamento');
      expect(possession.value, const Money.fromCents(30000000));
      expect(possession.ownerPersonId, anaId);
    });

    test('a gravação entra na fila de sincronização', () async {
      final id = await possessions.create(apartment());

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
        ('assets', id),
      ]);
    });

    test('edita o valor', () async {
      final id = await possessions.create(apartment());

      await possessions.update(id, apartment(valueCents: 31000000));

      expect(
        (await possessions.watchAll().first).single.value,
        const Money.fromCents(31000000),
      );
    });

    test('recusa bem sem descrição', () {
      expect(
        () => possessions.create(PossessionDraft(name: '')),
        throwsArgumentError,
      );
    });

    test('excluir esconde o bem e desfazer traz de volta', () async {
      final id = await possessions.create(apartment());

      await possessions.delete(id);
      expect(await possessions.watchAll().first, isEmpty);

      await possessions.restore(id);
      expect(await possessions.watchAll().first, hasLength(1));
    });

    test('editar um bem que não existe lança StateError', () {
      expect(
        () => possessions.update('nao-existe', apartment()),
        throwsStateError,
      );
    });

    test('o banco recusa valor negativo', () async {
      await expectLater(
        database.customStatement(
          'INSERT INTO assets (id, household_id, type, name, value_cents, '
          'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          ['x', householdId, 'outro', 'Bem', -1, _instant, _instant],
        ),
        throwsA(anything),
      );
    });
  });

  group('dívidas', () {
    DebtDraft carFinancing({int balanceCents = 3500000, int? dueDay = 10}) =>
        DebtDraft(
          name: 'Financiamento do carro',
          institution: 'Banco do Brasil',
          balance: Money.fromCents(balanceCents),
          installment: const Money.fromCents(89000),
          remainingInstallments: 36,
          dueDay: dueDay,
        );

    test('cadastra a dívida com parcela e dia de vencimento', () async {
      final id = await debts.create(carFinancing());

      final debt = (await debts.watchAll().first).single;
      expect(debt.id, id);
      expect(debt.type, DebtType.financing);
      expect(debt.institution, 'Banco do Brasil');
      expect(debt.balance, const Money.fromCents(3500000));
      expect(debt.installment, const Money.fromCents(89000));
      expect(debt.remainingInstallments, 36);
      expect(debt.dueDay, 10);
    });

    test('dia de vencimento e parcelas restantes são opcionais', () async {
      await debts.create(DebtDraft(name: 'Empréstimo com a família'));

      final debt = (await debts.watchAll().first).single;
      expect(debt.dueDay, isNull);
      expect(debt.remainingInstallments, isNull);
      expect(debt.isInAgenda, isFalse);
    });

    test('a gravação entra na fila de sincronização', () async {
      final id = await debts.create(carFinancing());

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => (entry.entity, entry.entityId)), [
        ('debts', id),
      ]);
    });

    test('atualizar o saldo e tirar o vencimento', () async {
      final id = await debts.create(carFinancing());

      await debts.update(id, carFinancing(balanceCents: 3000000, dueDay: null));

      final debt = (await debts.watchAll().first).single;
      expect(debt.balance, const Money.fromCents(3000000));
      expect(debt.dueDay, isNull);
    });

    test('recusa dia de vencimento fora de 1 a 31', () {
      expect(() => debts.create(carFinancing(dueDay: 32)), throwsArgumentError);
    });

    test('o banco recusa dia de vencimento 0', () async {
      await expectLater(
        database.customStatement(
          'INSERT INTO debts (id, household_id, type, name, due_day, '
          'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          ['x', householdId, 'emprestimo', 'Dívida', 0, _instant, _instant],
        ),
        throwsA(anything),
      );
    });

    test('excluir esconde a dívida e desfazer traz de volta', () async {
      final id = await debts.create(carFinancing());

      await debts.delete(id);
      expect(await debts.watchAll().first, isEmpty);

      await debts.restore(id);
      expect(await debts.watchAll().first, hasLength(1));
    });
  });

  group('fotografias do patrimônio', () {
    NetWorthSnapshot snapshot(int month, int assetsCents, int debtsCents) =>
        NetWorthSnapshot(
          month: Month(2026, month),
          assets: Money.fromCents(assetsCents),
          debts: Money.fromCents(debtsCents),
        );

    test('grava a fotografia do mês', () async {
      await snapshots.record(snapshot(12, 41000000, 12500000));

      expect(await snapshots.watchAll().first, [
        snapshot(12, 41000000, 12500000),
      ]);
    });

    test('gravar de novo no mesmo mês troca os valores', () async {
      await snapshots.record(snapshot(12, 41000000, 12500000));

      await snapshots.record(snapshot(12, 41500000, 12400000));

      expect(await snapshots.watchAll().first, [
        snapshot(12, 41500000, 12400000),
      ]);
    });

    test('valores iguais não gravam nada de novo', () async {
      await snapshots.record(snapshot(12, 41000000, 12500000));
      await database.delete(database.syncOutbox).go();

      await snapshots.record(snapshot(12, 41000000, 12500000));

      expect(await database.select(database.syncOutbox).get(), isEmpty);
    });

    test('lista do mês mais antigo ao mais novo', () async {
      await snapshots.record(snapshot(12, 3, 0));
      await snapshots.record(snapshot(10, 1, 0));
      await snapshots.record(snapshot(11, 2, 0));

      expect(
        [
          for (final point in await snapshots.watchAll().first)
            point.month.month,
        ],
        [10, 11, 12],
      );
    });

    test('a gravação entra na fila de sincronização', () async {
      await snapshots.record(snapshot(12, 100, 0));

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((entry) => entry.entity), ['net_worth_snapshots']);
    });
  });
}
