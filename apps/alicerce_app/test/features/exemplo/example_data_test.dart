import 'package:alicerce_app/features/exemplo/example_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a família de exemplo vem com lançamentos, contas e cartões', () async {
    final document = await loadExampleDocument(
      rootBundle,
      now: DateTime.utc(2026, 12, 16),
    );

    expect(document.tables['transactions'], isNotEmpty);
    expect(document.tables['accounts'], isNotEmpty);
    expect(document.tables['cards'], isNotEmpty);
  });
}
