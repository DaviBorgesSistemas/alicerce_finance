import 'dart:convert';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

/// Ids previsíveis: `id-1`, `id-2`...
final class _SequentialIds implements IdGenerator {
  var _count = 0;

  @override
  String newId() => 'id-${++_count}';
}

void main() {
  final now = DateTime.utc(2026, 12, 14, 18);

  /// Um backup do protótipo pequeno, com o jeito do arquivo real.
  Map<String, Object?> prototype() => {
    'version': 1,
    'profile': {
      'household': 'Ana, Davi e Elisa',
      'user': 'Davi',
      'members': ['Ana', 'Davi'],
      'dependents': ['Elisa'],
      'age': 38,
    },
    'groups': [
      {'id': 'renda', 'name': 'Renda', 'color': '#8cc63f', 'kind': 'income'},
      {
        'id': 'obrig',
        'name': 'Despesas obrigatórias',
        'color': '#1f6150',
        'kind': 'expense',
      },
    ],
    'categories': [
      {
        'id': 'renda',
        'group': 'renda',
        'name': 'Renda',
        'icon': 'money',
        'desc': 'Salário',
      },
      {
        'id': 'mercado',
        'group': 'obrig',
        'name': 'Mercado',
        'icon': 'cart',
        'desc': '',
      },
    ],
    'accounts': [
      {
        'id': 'nu_davi',
        'bank': 'Nubank',
        'owner': 'Davi',
        'color': '#820ad1',
        'initials': 'NU',
        'checking': 3318.39,
        'updatedAt': '2026-12-10',
      },
    ],
    'cards': [
      {
        'id': 'card_7772',
        'name': 'Nubank Platinum',
        'last4': '7772',
        'owner': 'Davi',
        'color': '#820ad1',
        'limit': 8850,
        'closingDay': 5,
        'dueDay': 12,
      },
    ],
    'transactions': <Object?>[
      {
        'id': 'seed0_0',
        'date': '2026-12-01',
        'categoryId': 'renda',
        'merchant': 'Empresa',
        'description': 'Salário Davi',
        'payment': 'nu_davi',
        'tag': '',
        'amount': 8000,
      },
      {
        'id': 'seed0_1',
        'date': '2026-12-10',
        'categoryId': 'mercado',
        'merchant': 'Padaria',
        'description': 'Pães e frios',
        'payment': 'card_7772',
        'tag': 'Férias',
        'amount': -45.8,
      },
      {
        'id': 'u1',
        'date': '2026-12-02',
        'categoryId': null,
        'merchant': '',
        'description': 'PIX ENVIADO',
        'payment': 'nu_davi',
        'tag': 'férias',
        'amount': -72,
      },
    ],
    'plan': {
      'renda': {'avg': 8000, 'goal': 8000},
    },
    'investments': [
      {'id': 'i1', 'product': 'CDB', 'balance': 2373.28},
    ],
    'debts': <Object?>[],
    'projects': <Object?>[],
    'emergencyMonths': 6,
    'investGoal': 500,
  };

  PrototypeBackupConversion convert(Map<String, Object?> state) =>
      PrototypeBackup.convert(
        jsonEncode(state),
        schemaVersion: 2,
        now: now,
        ids: _SequentialIds(),
      );

  List<BackupRow> rowsOf(PrototypeBackupConversion result, String table) =>
      result.document.tables[table]!;

  group('PrototypeBackup', () {
    test(
      'a família, as pessoas e as metas do perfil viram linhas do banco',
      () {
        final result = convert(prototype());

        final household = result.document.household;
        expect(household['name'], 'Ana, Davi e Elisa');
        expect(household['emergency_months'], 6);
        expect(household['monthly_invest_goal_cents'], 50000);
        expect(
          rowsOf(result, 'people').map((row) => (row['name'], row['kind'])),
          [('Ana', 'titular'), ('Davi', 'titular'), ('Elisa', 'dependente')],
        );
      },
    );

    test('reais viram centavos sem erro de arredondamento', () {
      final result = convert(prototype());

      final account = rowsOf(result, 'accounts').single;
      final amounts = rowsOf(
        result,
        'transactions',
      ).map((row) => row['amount_cents']);
      expect(account['balance_cents'], 331839);
      expect(amounts, [800000, -4580, -7200]);
    });

    test('categorias e classificações mantêm o código do protótipo', () {
      final result = convert(prototype());

      final groups = rowsOf(result, 'category_groups');
      final market = rowsOf(
        result,
        'categories',
      ).singleWhere((row) => row['code'] == 'mercado');
      final obrigGroup = groups.singleWhere((row) => row['code'] == 'obrig');
      expect(market['group_id'], obrigGroup['id']);
      expect(market['name'], 'Mercado');
    });

    test('compra no cartão depois do fechamento entra na fatura do mês '
        'seguinte', () {
      final result = convert(prototype());

      final purchase = rowsOf(
        result,
        'transactions',
      ).singleWhere((row) => row['description'] == 'Pães e frios');
      // Compra de 10/12, fecha dia 5 e vence dia 12: fatura de janeiro.
      expect(purchase['card_id'], isNotNull);
      expect(purchase['account_id'], isNull);
      expect(purchase['statement_month'], '2027-01');
    });

    test('lançamento em conta não tem mês de fatura', () {
      final result = convert(prototype());

      final salary = rowsOf(
        result,
        'transactions',
      ).singleWhere((row) => row['description'] == 'Salário Davi');
      expect(salary['account_id'], isNotNull);
      expect(salary['statement_month'], isNull);
    });

    test('lançamento sem categoria continua sem categoria', () {
      final result = convert(prototype());

      final pix = rowsOf(
        result,
        'transactions',
      ).singleWhere((row) => row['description'] == 'PIX ENVIADO');
      expect(pix['category_id'], isNull);
    });

    test('tags com o mesmo nome, em maiúsculas diferentes, viram uma só', () {
      final result = convert(prototype());

      expect(rowsOf(result, 'tags').map((row) => row['name']), ['Férias']);
      expect(rowsOf(result, 'transaction_tags'), hasLength(2));
    });

    test('todos os lançamentos apontam para o lote "backup_prototipo"', () {
      final result = convert(prototype());

      final batch = rowsOf(result, 'import_batches').single;
      expect(batch['source'], 'backup_prototipo');
      expect(batch['inserted'], 3);
      expect(
        rowsOf(
          result,
          'transactions',
        ).every((row) => row['import_batch_id'] == batch['id']),
        isTrue,
      );
    });

    test('o resultado passa na validação de um backup do Alicerce', () {
      final result = convert(prototype());

      final reread = BackupDocument.parse(
        result.document.toJson(),
        currentSchemaVersion: 2,
      );
      expect(reread.preview.transactionCount, 3);
      expect(reread.preview.accountCount, 1);
      expect(reread.preview.cardCount, 1);
    });

    test('lançamento de valor zero, de data inválida ou de conta que não '
        'existe é descartado e contado', () {
      final state = prototype();
      (state['transactions']! as List<Object?>).addAll([
        {'date': '2026-12-03', 'payment': 'nu_davi', 'amount': 0},
        {'date': '03/12/2026', 'payment': 'nu_davi', 'amount': -10},
        {'date': '2026-12-03', 'payment': 'conta_apagada', 'amount': -10},
      ]);

      final result = convert(state);

      expect(result.skippedTransactionCount, 3);
      expect(rowsOf(result, 'transactions'), hasLength(3));
    });

    test('avisa o que do protótipo o app ainda não recebe', () {
      final result = convert(prototype());

      // `debts` e `projects` estão vazios no arquivo: nada a avisar deles.
      expect(result.notCarriedOver, [
        'Plano (médias e metas)',
        'Investimentos',
      ]);
    });

    test('cartão com final que não são 4 dígitos é recusado', () {
      final state = prototype();
      ((state['cards']! as List<Object?>).single!
              as Map<String, Object?>)['last4'] =
          '77';

      expect(() => convert(state), throwsA(isA<InconsistentBackup>()));
    });

    test('texto que não é um backup do protótipo é recusado', () {
      for (final text in ['não é json', '{"version": 2}', '[]']) {
        expect(
          () => PrototypeBackup.convert(text, schemaVersion: 2, now: now),
          throwsA(isA<UnreadableBackup>()),
          reason: text,
        );
      }
    });
  });
}
