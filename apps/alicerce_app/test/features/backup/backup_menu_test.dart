import 'dart:convert';

import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/session/session.dart';
import 'package:alicerce_app/app/shell/top_bar.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/backup/backup_files.dart';
import 'package:alicerce_app/features/familia/family_providers.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// A sessão aberta de sempre, que só anota o pedido de reler a família.
class _RecordingSession extends SessionController {
  _RecordingSession(this.fixed);

  final Unlocked fixed;
  var reloadCount = 0;

  @override
  SessionState build() => fixed;

  @override
  Future<void> reloadHousehold() async => reloadCount++;
}

final class _FakeBackupRepository implements BackupRepository {
  _FakeBackupRepository(this.document);

  final BackupDocument document;
  final restored = <BackupDocument>[];

  @override
  Future<BackupDocument> export() async => document;

  @override
  Future<void> restore(BackupDocument backup) async => restored.add(backup);

  @override
  Future<String> exportTransactionsCsv() async => 'Data;Valor\r\n';
}

final class _FakeBackupFiles implements BackupFiles {
  /// O texto que o "seletor" devolve ao pedir um backup; `null` = cancelou.
  String? pickedText;

  /// Nome sugerido → conteúdo, dos arquivos salvos.
  final saved = <String, String>{};

  @override
  Future<String?> saveText({
    required String suggestedName,
    required String content,
    required XTypeGroup type,
  }) async {
    saved[suggestedName] = content;
    return r'C:\Backups\' + suggestedName;
  }

  @override
  Future<String?> pickBackupText() async => pickedText;
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final document = BackupDocument(
    schemaVersion: currentSchemaVersion,
    exportedAt: DateTime.utc(2026, 12, 10, 15),
    tables: {
      'households': [
        {'id': 'fam-1', 'name': 'Ana e Davi'},
      ],
      'accounts': [
        {'id': 'conta-1', 'household_id': 'fam-1', 'deleted_at': null},
      ],
      'transactions': [
        {'id': 't-1', 'household_id': 'fam-1', 'deleted_at': null},
      ],
    },
  );

  late _FakeBackupRepository repository;
  late _FakeBackupFiles files;
  late _RecordingSession session;

  Future<void> pumpMenu(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final writer = await tester.runAsync(() => SyncedWriter.open(database));
    session = _RecordingSession(
      Unlocked(
        OpenConnection(database: database, writer: writer!),
        const Household(
          id: 'fam-1',
          name: 'Ana e Davi',
          emergencyMonths: 6,
          monthlyInvestGoalCents: 0,
          createdAt: '',
          updatedAt: '',
        ),
      ),
    );
    repository = _FakeBackupRepository(document);
    files = _FakeBackupFiles();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(() => session),
          householdNameProvider.overrideWith((_) => Stream.value('Ana e Davi')),
          backupRepositoryProvider.overrideWithValue(repository),
          backupFilesProvider.overrideWithValue(files),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 14)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: TopBar(title: 'Lançamentos', subtitle: 'Entradas e saídas'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana e Davi'));
    await tester.pumpAndSettle();
  }

  testWidgets('exportar backup salva o arquivo com a data e avisa que ele não '
      'é criptografado', (tester) async {
    await pumpMenu(tester);

    await tester.tap(find.text('Exportar backup'));
    await tester.pumpAndSettle();

    expect(files.saved.keys, ['alicerce-backup-2026-12-14.json']);
    final saved = BackupDocument.parse(
      files.saved.values.single,
      currentSchemaVersion: currentSchemaVersion,
    );
    expect(saved.preview.transactionCount, 1);
    expect(find.text('Backup salvo'), findsOneWidget);
    expect(
      find.textContaining(r'C:\Backups\alicerce-backup-2026-12-14.json'),
      findsOneWidget,
    );
    expect(find.textContaining('não é criptografado'), findsOneWidget);
  });

  testWidgets('exportar lançamentos salva um CSV', (tester) async {
    await pumpMenu(tester);

    await tester.tap(find.text('Exportar lançamentos (CSV)'));
    await tester.pumpAndSettle();

    expect(files.saved, {
      'alicerce-lancamentos-2026-12-14.csv': 'Data;Valor\r\n',
    });
    expect(find.text('Lançamentos exportados'), findsOneWidget);
  });

  testWidgets('importar backup mostra o resumo e só substitui depois de '
      'confirmar', (tester) async {
    await pumpMenu(tester);
    files.pickedText = document.toJson();

    await tester.tap(find.text('Importar backup'));
    await tester.pumpAndSettle();

    expect(find.text('Restaurar este backup?'), findsOneWidget);
    expect(find.textContaining('família Ana e Davi'), findsOneWidget);
    expect(
      find.textContaining('1 lançamento, 1 conta e 0 cartões'),
      findsOneWidget,
    );
    expect(find.textContaining('não dá para desfazer'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.restored, isEmpty);

    await tester.tap(find.byType(MenuAnchor).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substituir meus dados'));
    await tester.pumpAndSettle();

    expect(repository.restored, hasLength(1));
    expect(session.reloadCount, 1);
    expect(find.text('Backup restaurado.'), findsOneWidget);
  });

  testWidgets('arquivo que não é backup mostra a mensagem, sem restaurar', (
    tester,
  ) async {
    await pumpMenu(tester);
    files.pickedText = '{ isto não é um backup';

    await tester.tap(find.text('Importar backup'));
    await tester.pumpAndSettle();

    expect(find.textContaining('não é um backup do Alicerce'), findsOneWidget);
    expect(find.text('Restaurar este backup?'), findsNothing);
    expect(repository.restored, isEmpty);
  });

  testWidgets('cancelar a escolha do arquivo não faz nada', (tester) async {
    await pumpMenu(tester);
    files.pickedText = null;

    await tester.tap(find.text('Importar backup'));
    await tester.pumpAndSettle();

    expect(find.text('Restaurar este backup?'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('importar backup do protótipo converte o arquivo, avisa o que '
      'não entra e só substitui depois de confirmar', (tester) async {
    await pumpMenu(tester);
    files.pickedText = jsonEncode({
      'version': 1,
      'profile': {
        'household': 'Ana e Davi',
        'members': ['Ana', 'Davi'],
        'dependents': <String>[],
      },
      'groups': [
        {'id': 'renda', 'name': 'Renda', 'color': '#8cc63f', 'kind': 'income'},
      ],
      'categories': [
        {'id': 'renda', 'group': 'renda', 'name': 'Renda', 'icon': 'money'},
      ],
      'accounts': [
        {
          'id': 'nu',
          'bank': 'Nubank',
          'owner': 'Davi',
          'color': '#820ad1',
          'initials': 'NU',
          'checking': 10.5,
        },
      ],
      'cards': <Object?>[],
      'transactions': [
        {
          'date': '2026-12-01',
          'categoryId': 'renda',
          'payment': 'nu',
          'amount': 8000,
        },
        {'date': '2026-12-02', 'payment': 'nu', 'amount': 0},
      ],
      'investments': [
        {'id': 'i1', 'balance': 100},
      ],
    });

    await tester.tap(find.text('Importar backup do protótipo'));
    await tester.pumpAndSettle();

    expect(find.text('Restaurar este backup?'), findsOneWidget);
    expect(
      find.textContaining('Backup do protótipo da família Ana e Davi'),
      findsOneWidget,
    );
    expect(
      find.textContaining('1 lançamento, 1 conta e 0 cartões'),
      findsOneWidget,
    );
    expect(find.textContaining('Investimentos'), findsOneWidget);
    expect(find.textContaining('1 lançamento ficou de fora'), findsOneWidget);
    expect(repository.restored, isEmpty);

    await tester.tap(find.text('Substituir meus dados'));
    await tester.pumpAndSettle();

    final restored = repository.restored.single;
    expect(restored.tables['transactions']!.single['amount_cents'], 800000);
    expect(session.reloadCount, 1);
  });

  testWidgets('arquivo que não é do protótipo mostra a mensagem, sem '
      'restaurar', (tester) async {
    await pumpMenu(tester);
    files.pickedText = document.toJson();

    await tester.tap(find.text('Importar backup do protótipo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('não é um backup do Alicerce'), findsOneWidget);
    expect(repository.restored, isEmpty);
  });
}
