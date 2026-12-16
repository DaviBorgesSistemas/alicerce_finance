import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/backup/backup_files.dart';
import 'package:alicerce_app/features/backup/backup_providers.dart';
import 'package:alicerce_app/features/backup/widgets/backup_reminder_card.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_backup_files.dart';

/// O botão só chega a abrir a pergunta da senha; o backup em si não roda.
class _UnusedBackupRepository extends Fake implements BackupRepository {}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<void> pumpCard(WidgetTester tester, {required bool isDue}) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          backupReminderDueProvider.overrideWith((_) => Stream.value(isDue)),
          backupSettingsRepositoryProvider.overrideWithValue(
            FakeBackupSettingsRepository(),
          ),
          backupRepositoryProvider.overrideWithValue(_UnusedBackupRepository()),
          backupFilesProvider.overrideWithValue(FakeBackupFiles()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 16)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: BackupReminderCard()),
        ),
      ),
    );
  }

  testWidgets('com o último backup vencido, avisa e oferece fazer agora', (
    tester,
  ) async {
    await pumpCard(tester, isDue: true);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Faz tempo que vocês não fazem backup'),
      findsOneWidget,
    );
    expect(find.text('Fazer backup agora'), findsOneWidget);
  });

  testWidgets('"Fazer backup agora" abre a escolha de proteger com senha', (
    tester,
  ) async {
    await pumpCard(tester, isDue: true);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fazer backup agora'));
    await tester.pumpAndSettle();

    expect(find.text('Proteger o backup com senha?'), findsOneWidget);
  });

  testWidgets('com backup em dia, não mostra nada', (tester) async {
    await pumpCard(tester, isDue: false);
    await tester.pumpAndSettle();

    expect(find.textContaining('backup'), findsNothing);
  });
}
