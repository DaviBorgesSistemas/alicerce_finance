import 'package:alicerce_app/app/commands/app_command.dart';
import 'package:alicerce_app/app/navigation/destinations.dart';
import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/session/session.dart';
import 'package:alicerce_app/app/shell/app_shortcuts.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/busca/search_palette.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../contas/fake_repositories.dart';
import '../lancamentos/fake_lancamentos_repositories.dart';

import '../backup/fake_backup_files.dart';

/// A sessão não importa aqui: só precisa existir para o menu de backup.
class _FixedSession extends SessionController {
  @override
  SessionState build() => const NeedsPassword();
}

final class _NoBackupRepository implements BackupRepository {
  @override
  Future<BackupDocument> export() => throw UnimplementedError();

  @override
  Future<void> restore(BackupDocument backup) => throw UnimplementedError();

  @override
  Future<String> exportTransactionsCsv() => throw UnimplementedError();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const obrigatorias = CategoryGroup(
    id: 'g-obrig',
    name: 'Despesas obrigatórias',
    kind: CategoryGroupKind.expense,
    colorHex: '#1f6150',
  );
  const mercado = Category(
    id: 'c-mercado',
    name: 'Mercado',
    iconName: 'cart',
    group: obrigatorias,
  );
  final nubank = Account(
    id: 'conta-nubank',
    institution: 'Nubank',
    type: AccountType.checking,
    colorHex: '#820ad1',
    initials: 'NU',
    balance: const Money.fromCents(331839),
  );
  final padaria = Transaction(
    id: 'tx-padaria',
    date: DateTime(2026, 11, 20),
    amount: const Money.fromCents(-2500),
    means: AccountMeans(nubank.id),
    merchant: 'Padaria Pão Quente',
    description: 'Pães e frios',
  );

  /// Uma "tela" de cada rota do menu que só escreve o caminho em que está,
  /// com um campo de texto e um botão para abrir a busca.
  Future<FakeTransactionRepository> pumpApp(
    WidgetTester tester, {
    bool shouldFailSearch = false,
  }) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final transactions = FakeTransactionRepository([padaria])
      ..shouldFail = shouldFailSearch;
    final router = GoRouter(
      initialLocation: Destination.inicio.path,
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShortcuts(
            child: Scaffold(
              body: Column(
                children: [
                  Text('Tela: ${state.uri.path}'),
                  const TextField(key: Key('campo-de-texto')),
                  Builder(
                    builder: (context) => TextButton(
                      onPressed: () => showSearchPalette(context),
                      child: const Text('Abrir busca'),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
          routes: [
            for (final destination in Destination.values)
              GoRoute(
                path: destination.path,
                builder: (_, _) => const SizedBox.shrink(),
              ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_FixedSession.new),
          personRepositoryProvider.overrideWithValue(FakePersonRepository([])),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository([nubank]),
          ),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository([mercado]),
          ),
          transactionRepositoryProvider.overrideWithValue(transactions),
          categorizationRuleRepositoryProvider.overrideWithValue(
            FakeCategorizationRuleRepository(),
          ),
          backupRepositoryProvider.overrideWithValue(_NoBackupRepository()),
          backupSettingsRepositoryProvider.overrideWithValue(
            FakeBackupSettingsRepository(),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 13)),
        ],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return transactions;
  }

  Future<void> pressCtrlK(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  /// Digita na busca e espera a pausa de 150 ms antes de procurar.
  Future<void> typeInSearch(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).last, text);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  group('busca global', () {
    testWidgets('Ctrl+K abre a busca, com as ações no alto da lista', (
      tester,
    ) async {
      await pumpApp(tester);

      await pressCtrlK(tester);

      expect(find.text('AÇÕES'), findsOneWidget);
      expect(find.text('Novo lançamento'), findsOneWidget);
      expect(find.text('Nova transferência entre contas'), findsOneWidget);
    });

    testWidgets('o botão da barra também abre a busca', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Abrir busca'));
      await tester.pumpAndSettle();

      expect(find.text('AÇÕES'), findsOneWidget);
    });

    testWidgets('escolher uma tela leva a ela e fecha a busca', (tester) async {
      await pumpApp(tester);
      await pressCtrlK(tester);

      await typeInSearch(tester, 'patrimonio');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Tela: /patrimonio'), findsOneWidget);
      expect(find.text('AÇÕES'), findsNothing);
    });

    testWidgets('as setas mudam a linha escolhida e Enter abre a escolhida', (
      tester,
    ) async {
      await pumpApp(tester);
      await pressCtrlK(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // A linha 0 é "Novo lançamento"; descer, descer e subir deixa na
      // linha 1, "Nova transferência", que abre o painel em Lançamentos.
      expect(find.text('Tela: /lancamentos'), findsOneWidget);
      expect(find.text('Transferência'), findsWidgets);
    });

    testWidgets('acha lançamento de outro mês e mostra o valor', (
      tester,
    ) async {
      await pumpApp(tester);
      await pressCtrlK(tester);

      await typeInSearch(tester, 'padaria');

      expect(find.text('LANÇAMENTOS'), findsOneWidget);
      expect(find.text('Pães e frios'), findsOneWidget);
      expect(find.text('20/11/2026 · Padaria Pão Quente'), findsOneWidget);
    });

    testWidgets('escolher um lançamento abre a edição dele em Lançamentos', (
      tester,
    ) async {
      await pumpApp(tester);
      await pressCtrlK(tester);
      await typeInSearch(tester, 'padaria');

      await tester.tap(find.text('Pães e frios'));
      await tester.pumpAndSettle();

      expect(find.text('Tela: /lancamentos'), findsOneWidget);
      expect(find.text('Editar lançamento'), findsOneWidget);
    });

    testWidgets('texto sem resultado diz o que foi buscado', (tester) async {
      await pumpApp(tester);
      await pressCtrlK(tester);

      await typeInSearch(tester, 'xyzzy');

      expect(
        find.textContaining('Nada encontrado para “xyzzy”'),
        findsOneWidget,
      );
    });

    testWidgets('se a busca nos lançamentos falha, o resto continua '
        'funcionando e o aviso aparece', (tester) async {
      await pumpApp(tester, shouldFailSearch: true);
      await pressCtrlK(tester);

      await typeInSearch(tester, 'contas');

      expect(find.text('Contas e cartões'), findsOneWidget);
      expect(
        find.textContaining('Não foi possível buscar nos lançamentos'),
        findsOneWidget,
      );
    });

    testWidgets('Esc fecha a busca sem fazer nada', (tester) async {
      await pumpApp(tester);
      await pressCtrlK(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('AÇÕES'), findsNothing);
      expect(find.text('Tela: /inicio'), findsOneWidget);
    });
  });

  group('atalhos de teclado', () {
    testWidgets('"/" abre a busca', (tester) async {
      await pumpApp(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.pumpAndSettle();

      expect(find.text('AÇÕES'), findsOneWidget);
    });

    testWidgets('N abre o painel de novo lançamento', (tester) async {
      await pumpApp(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();

      expect(find.text('Tela: /lancamentos'), findsOneWidget);
      expect(find.text('Novo lançamento'), findsWidgets);
    });

    testWidgets('G e depois uma letra vai para a tela dela', (tester) async {
      await pumpApp(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();

      expect(find.text('Tela: /contas'), findsOneWidget);
    });

    testWidgets('a letra sozinha, sem o G antes, não navega', (tester) async {
      await pumpApp(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();

      expect(find.text('Tela: /inicio'), findsOneWidget);
    });

    testWidgets('passada a janela de 1,2 s, a letra depois do G é ignorada', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();

      expect(find.text('Tela: /inicio'), findsOneWidget);
    });

    testWidgets('? mostra a lista de atalhos', (tester) async {
      await pumpApp(tester);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '?');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();

      expect(find.text('Atalhos de teclado'), findsOneWidget);
      expect(find.text('Buscar em tudo'), findsWidgets);
    });

    testWidgets('digitando num campo de texto, as letras não disparam '
        'atalhos', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('campo-de-texto')));
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.keyN, character: 'n');
      await tester.pumpAndSettle();

      expect(find.text('Tela: /inicio'), findsOneWidget);
      expect(find.text('Novo lançamento'), findsNothing);
    });

    testWidgets('Ctrl+K funciona até com o cursor num campo de texto', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('campo-de-texto')));
      await tester.pump();

      await pressCtrlK(tester);

      expect(find.text('AÇÕES'), findsOneWidget);
    });
  });

  test('cada tela com atalho tem uma letra diferente', () {
    final letters = [
      for (final destination in Destination.values)
        if (destination.goToKey != null) destination.goToKey,
    ];

    expect(letters.toSet(), hasLength(letters.length));
    expect(AppCommand.values, isNotEmpty);
  });
}
