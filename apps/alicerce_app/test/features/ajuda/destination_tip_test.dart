import 'dart:async';

import 'package:alicerce_app/app/navigation/destinations.dart';
import 'package:alicerce_app/app/session/repositories.dart';
import 'package:alicerce_app/app/theme/app_theme.dart';
import 'package:alicerce_app/features/ajuda/destination_tip.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late _FakeTipsRepository repository;

  Future<void> pumpTip(
    WidgetTester tester, {
    Set<String> dismissed = const {},
  }) {
    repository = _FakeTipsRepository(dismissed);
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          firstUseTipsRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: DestinationTip(destination: Destination.lancamentos),
          ),
        ),
      ),
    );
  }

  testWidgets('mostra a dica da tela que ainda não foi dispensada', (
    tester,
  ) async {
    await pumpTip(tester);
    await tester.pump();

    expect(find.textContaining('para onde o dinheiro foi'), findsOneWidget);
    expect(find.text('Entendi'), findsOneWidget);
  });

  testWidgets('"Entendi" dispensa a dica e ela some', (tester) async {
    await pumpTip(tester);
    await tester.pump();

    await tester.tap(find.text('Entendi'));
    await tester.pump();
    await tester.pump();

    expect(repository.dismissed, {Destination.lancamentos.name});
    expect(find.text('Entendi'), findsNothing);
  });

  testWidgets('dica já dispensada não aparece', (tester) async {
    await pumpTip(tester, dismissed: {Destination.lancamentos.name});
    await tester.pump();

    expect(find.text('Entendi'), findsNothing);
  });
}

final class _FakeTipsRepository implements FirstUseTipsRepository {
  _FakeTipsRepository(Set<String> initial) : dismissed = {...initial};

  final Set<String> dismissed;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<Set<String>> watchDismissedTipIds() async* {
    yield {...dismissed};
    await for (final _ in _changes.stream) {
      yield {...dismissed};
    }
  }

  @override
  Future<void> dismiss(String tipId) async {
    dismissed.add(tipId);
    _changes.add(null);
  }

  @override
  Future<void> showAllAgain() async {
    dismissed.clear();
    _changes.add(null);
  }
}
