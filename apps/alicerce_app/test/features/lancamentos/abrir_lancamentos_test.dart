import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/agenda/agenda_providers.dart';
import 'package:alicerce_app/features/contas/contas_providers.dart';
import 'package:alicerce_app/features/lancamentos/lancamentos_page.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../categorias/fake_category_catalog.dart';
import '../contas/fake_repositories.dart';
import 'fake_lancamentos_repositories.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  // O Riverpod 3.3.2 quebrava aqui com "setState() or markNeedsBuild() called
  // during build": a tabela recalculava as contas e os cartões no próprio
  // build e, com isso, avisava os rótulos da Agenda, já fechada.
  testWidgets(
    'abre depois de uma conta mudar com a Agenda já visitada e fechada',
    (tester) async {
      final accounts = FakeAccountRepository([
        Account(
          id: 'conta-nubank',
          institution: 'Nubank',
          type: AccountType.checking,
          colorHex: '#820ad1',
          initials: 'NU',
          balance: const Money.fromCents(331839),
        ),
      ]);
      final container = ProviderContainer(
        overrides: [
          personRepositoryProvider.overrideWithValue(
            FakePersonRepository(const []),
          ),
          accountRepositoryProvider.overrideWithValue(accounts),
          creditCardRepositoryProvider.overrideWithValue(
            FakeCreditCardRepository(),
          ),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(const []),
          ),
          categoryCatalogRepositoryProvider.overrideWithValue(
            FakeCategoryCatalog(
              groups: const [],
              categories: const [],
              subcategories: const [],
            ),
          ),
          transactionRepositoryProvider.overrideWithValue(
            FakeTransactionRepository(const []),
          ),
          categorizationRuleRepositoryProvider.overrideWithValue(
            FakeCategorizationRuleRepository(),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 13)),
        ],
      );
      addTearDown(container.dispose);

      Future<void> pumpScreen(Widget screen) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildAppTheme(),
              home: Scaffold(body: screen),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Os alertas da barra superior observam as contas em todas as telas.
      container.listen(accountsProvider, (_, _) {});
      final agendaLabels = container.listen(agendaLabelsProvider, (_, _) {});
      await pumpScreen(const SizedBox());
      agendaLabels.close();

      await accounts.updateBalance(
        'conta-nubank',
        const Money.fromCents(500000),
      );
      await tester.pumpAndSettle();
      await pumpScreen(const LancamentosPage());

      expect(tester.takeException(), isNull);
      expect(find.text('Dezembro de 2026'), findsOneWidget);
    },
  );
}
