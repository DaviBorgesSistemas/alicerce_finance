import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  const generator = UuidV7Generator();

  test('gera UUID versão 7 no formato padrão', () {
    final id = generator.newId();

    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test('ids gerados em sequência não se repetem e seguem a ordem do tempo', () {
    final ids = [for (var index = 0; index < 1000; index++) generator.newId()];

    expect(ids.toSet(), hasLength(1000));
    // Os 12 primeiros dígitos são o instante em milissegundos.
    final instants = [
      for (final id in ids) id.replaceAll('-', '').substring(0, 12),
    ];
    expect(instants, orderedEquals([...instants]..sort()));
  });
}
