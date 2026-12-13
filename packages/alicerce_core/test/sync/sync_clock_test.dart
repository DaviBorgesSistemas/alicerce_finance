import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  final dezembro13 = DateTime.utc(2026, 12, 13, 14, 5);

  test('com relógio normal, entrega a hora atual', () {
    final clock = SyncClock(now: () => dezembro13);

    expect(clock.tick(), dezembro13);
  });

  test('duas gravações no mesmo milissegundo não repetem o instante', () {
    final clock = SyncClock(now: () => dezembro13);

    final first = clock.tick();
    final second = clock.tick();

    expect(second, first.add(const Duration(milliseconds: 1)));
  });

  test('relógio atrasado: a gravação nova fica depois da maior já vista', () {
    final umaHoraDepois = dezembro13.add(const Duration(hours: 1));
    final clock = SyncClock(now: () => dezembro13)..observe(umaHoraDepois);

    expect(clock.tick(), umaHoraDepois.add(const Duration(milliseconds: 1)));
  });

  test('instante antigo observado não faz o relógio voltar', () {
    final clock = SyncClock(now: () => dezembro13)..observe(DateTime.utc(2020));

    expect(clock.tick(), dezembro13);
  });

  test('descarta microssegundos (o banco guarda milissegundos)', () {
    final clock = SyncClock(
      now: () => DateTime.utc(2026, 12, 13, 14, 5, 0, 123, 456),
    );

    expect(clock.tick(), DateTime.utc(2026, 12, 13, 14, 5, 0, 123));
  });

  group('formatInstant', () {
    test('UTC, milissegundos e sempre o mesmo tamanho', () {
      expect(
        formatInstant(DateTime.utc(2026, 12, 13, 14, 5)),
        '2026-12-13T14:05:00.000Z',
      );
      expect(
        formatInstant(DateTime.utc(2026, 1, 2, 3, 4, 5, 6, 789)),
        '2026-01-02T03:04:05.006Z',
      );
    });

    test('ida e volta', () {
      final instant = DateTime.utc(2026, 12, 13, 14, 5, 9, 42);

      expect(parseInstant(formatInstant(instant)), instant);
    });
  });
}
