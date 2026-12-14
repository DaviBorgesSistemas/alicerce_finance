import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase database;
  late SyncedWriter writer;
  late String householdId;
  late DriftBackupRepository backup;
  late String nubankId;
  late String platinumId;

  Future<AppDatabase> newDatabase() async =>
      AppDatabase(NativeDatabase.memory());

  Future<String> newFamily(AppDatabase target, SyncedWriter targetWriter) =>
      createFamily(
        database: target,
        writer: targetWriter,
        ids: const UuidV7Generator(),
        draft: FamilyDraft(
          householdName: 'Ana e Davi',
          holders: ['Ana', 'Davi'],
        ),
      );

  setUp(() async {
    database = await newDatabase();
    writer = await SyncedWriter.open(database);
    householdId = await newFamily(database, writer);
    nubankId = await DriftAccountRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    ).create(AccountDraft(institution: 'Nubank', colorHex: '#8a05be'));
    platinumId =
        await DriftCreditCardRepository(
          database: database,
          writer: writer,
          householdId: householdId,
        ).create(
          CreditCardDraft(
            name: 'Nubank Platinum',
            lastFourDigits: '7772',
            closingDay: 5,
            dueDay: 15,
            colorHex: '#820ad1',
          ),
        );
    final transactions = DriftTransactionRepository(
      database: database,
      writer: writer,
      householdId: householdId,
    );
    await transactions.create(
      TransactionDraft(
        direction: TransactionDirection.expense,
        amount: const Money.fromCents(45990),
        date: DateTime(2026, 12, 10),
        means: AccountMeans(nubankId),
        merchant: 'Supermercado Boa Compra',
        tags: ['Casa'],
      ),
    );
    await transactions.create(
      TransactionDraft(
        direction: TransactionDirection.expense,
        amount: const Money.fromCents(30000),
        date: DateTime(2026, 12, 3),
        means: CardMeans(platinumId),
        merchant: 'Loja de Eletrônicos',
        installmentCount: 3,
      ),
    );
    backup = DriftBackupRepository(
      database: database,
      writer: writer,
      householdId: householdId,
      now: () => DateTime.utc(2026, 12, 14, 18),
    );
  });

  tearDown(() => database.close());

  Future<int> countRows(AppDatabase target, String table) async {
    final row = await target
        .customSelect('SELECT COUNT(*) AS total FROM "$table"')
        .getSingle();
    return row.read<int>('total');
  }

  /// Faz o backup passar pelo texto do arquivo, como no uso real.
  Future<BackupDocument> exportedAndReread() async {
    final exported = await backup.export();
    return BackupDocument.parse(
      exported.toJson(),
      currentSchemaVersion: currentSchemaVersion,
    );
  }

  group('exportar', () {
    test('leva as tabelas da família, com a data da exportação', () async {
      final exported = await backup.export();

      expect(exported.exportedAt, DateTime.utc(2026, 12, 14, 18));
      expect(exported.schemaVersion, currentSchemaVersion);
      expect(exported.household['name'], 'Ana e Davi');
      expect(exported.tables['people'], hasLength(2));
      expect(exported.tables['transactions'], hasLength(4));
      expect(exported.tables['categories'], isNotEmpty);
    });

    test('não leva as tabelas que ficam só neste computador', () async {
      final exported = await backup.export();

      const localOnly = ['settings', 'audit_log', 'sync_outbox', 'sync_peers'];
      expect(
        exported.tables.keys.toSet().intersection(localOnly.toSet()),
        isEmpty,
      );
    });

    test('lançamento excluído vai junto, marcado como excluído', () async {
      final transactions = DriftTransactionRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      );
      final month = await transactions.watchMonth(Month(2026, 12)).first;
      await transactions.delete([month.first.id]);

      final rows = (await backup.export()).tables['transactions']!;

      expect(rows, hasLength(4));
      expect(rows.where((row) => row['deleted_at'] != null), hasLength(1));
    });
  });

  group('restaurar', () {
    late AppDatabase target;
    late SyncedWriter targetWriter;

    setUp(() async {
      target = await newDatabase();
      targetWriter = await SyncedWriter.open(target);
    });

    tearDown(() => target.close());

    DriftBackupRepository repositoryOf(
      AppDatabase db,
      SyncedWriter w,
      String id,
    ) => DriftBackupRepository(database: db, writer: w, householdId: id);

    test('num banco com outra família, deixa só os dados do backup', () async {
      final otherHouseholdId = await newFamily(target, targetWriter);
      final original = await exportedAndReread();

      await repositoryOf(
        target,
        targetWriter,
        otherHouseholdId,
      ).restore(original);

      final restored = await repositoryOf(
        target,
        targetWriter,
        householdId,
      ).export();
      expect(restored.household['id'], householdId);
      expect(await countRows(target, 'households'), 1);
      for (final MapEntry(:key, :value) in original.tables.entries) {
        expect(restored.tables[key], value, reason: 'tabela $key');
      }
    });

    test(
      'as somas dos lançamentos são as mesmas depois de restaurar',
      () async {
        final original = await exportedAndReread();
        await newFamily(target, targetWriter);

        await repositoryOf(target, targetWriter, householdId).restore(original);

        Future<int> sumOf(AppDatabase db) async =>
            (await db
                    .customSelect(
                      'SELECT SUM(amount_cents) AS total FROM transactions',
                    )
                    .getSingle())
                .read<int>('total');
        expect(await sumOf(target), await sumOf(database));
        expect(await sumOf(target), -(45990 + 30000));
      },
    );

    test('tudo o que foi restaurado entra na fila de sincronização', () async {
      final original = await exportedAndReread();
      await newFamily(target, targetWriter);

      await repositoryOf(target, targetWriter, householdId).restore(original);

      final queued = await countRows(target, 'sync_outbox');
      final restoredRows = original.tables.values.fold<int>(
        0,
        (total, rows) => total + rows.length,
      );
      expect(queued, restoredRows);
    });

    test(
      'depois de restaurar, a próxima gravação fica depois das restauradas',
      () async {
        final original = await exportedAndReread();
        final future = '2030-01-01T00:00:00.000Z';
        original.tables['accounts']!.single['updated_at'] = future;
        await newFamily(target, targetWriter);
        await repositoryOf(target, targetWriter, householdId).restore(original);

        await DriftAccountRepository(
          database: target,
          writer: targetWriter,
          householdId: householdId,
        ).updateBalance(nubankId, const Money.fromCents(100));

        final account = await target
            .customSelect('SELECT updated_at FROM accounts')
            .getSingle();
        expect(
          account.read<String>('updated_at').compareTo(future),
          greaterThan(0),
        );
      },
    );

    test(
      'backup com lançamento de conta que não existe não muda nada',
      () async {
        final otherHouseholdId = await newFamily(target, targetWriter);
        final broken = await exportedAndReread();
        broken.tables['transactions']!.first['account_id'] = 'conta-fantasma';
        broken.tables['transactions']!.first['card_id'] = null;

        await expectLater(
          repositoryOf(target, targetWriter, otherHouseholdId).restore(broken),
          throwsA(isA<InconsistentBackup>()),
        );

        expect(await countRows(target, 'transactions'), 0);
        expect(await countRows(target, 'people'), 2);
        final remaining = await target
            .customSelect('SELECT id FROM households')
            .getSingle();
        expect(remaining.read<String>('id'), otherHouseholdId);
      },
    );

    test(
      'valor que o banco não aceita (lançamento de valor zero) é recusado',
      () async {
        final otherHouseholdId = await newFamily(target, targetWriter);
        final broken = await exportedAndReread();
        broken.tables['transactions']!.first['amount_cents'] = 0;

        await expectLater(
          repositoryOf(target, targetWriter, otherHouseholdId).restore(broken),
          throwsA(isA<InconsistentBackup>()),
        );

        expect(await countRows(target, 'transactions'), 0);
      },
    );

    test(
      'tabela ou coluna que não existem são recusadas, sem virar SQL',
      () async {
        final otherHouseholdId = await newFamily(target, targetWriter);
        final withUnknownTable = await exportedAndReread();
        withUnknownTable.tables['users; DROP TABLE people'] = [
          {'id': 'x', 'household_id': householdId},
        ];
        final withUnknownColumn = await exportedAndReread();
        withUnknownColumn
                .tables['accounts']!
                .first['x") ; DROP TABLE people;--'] =
            'x';

        final repository = repositoryOf(target, targetWriter, otherHouseholdId);
        await expectLater(
          repository.restore(withUnknownTable),
          throwsA(isA<InconsistentBackup>()),
        );
        await expectLater(
          repository.restore(withUnknownColumn),
          throwsA(isA<InconsistentBackup>()),
        );
        expect(await countRows(target, 'people'), 2);
      },
    );
  });

  group('exportar lançamentos em CSV', () {
    test('lista os lançamentos com nomes de conta, cartão e tags', () async {
      final csv = await backup.exportTransactionsCsv();

      final lines = csv.substring(1).trimRight().split('\r\n');
      expect(lines, hasLength(1 + 4));
      expect(lines[1], startsWith('03/12/2026;Loja de Eletrônicos;'));
      expect(lines[1], contains(';Nubank Platinum;-100,00;1/3;'));
      expect(lines[2], startsWith('10/12/2026;Supermercado Boa Compra;'));
      expect(lines[2], contains(';Nubank;-459,90;;Casa;'));
      expect(lines.last, contains(';Nubank Platinum;-100,00;3/3;'));
    });

    test('lançamento excluído não aparece', () async {
      final transactions = DriftTransactionRepository(
        database: database,
        writer: writer,
        householdId: householdId,
      );
      final december = await transactions.watchMonth(Month(2026, 12)).first;
      await transactions.delete([for (final t in december) t.id]);

      final csv = await backup.exportTransactionsCsv();

      // Só ficam o cabeçalho e as duas parcelas de janeiro e fevereiro.
      expect(csv.substring(1).trimRight().split('\r\n'), hasLength(3));
    });
  });
}
