import 'package:alicerce_core/alicerce_core.dart';
import 'package:test/test.dart';

void main() {
  test('as 4 primeiras tentativas erradas não esperam', () {
    final throttle = UnlockThrottle();

    for (var attempt = 0; attempt < 4; attempt++) {
      throttle.recordFailure();
    }

    expect(throttle.remainingWait, Duration.zero);
  });

  test('a partir da 5ª, espera 30 s e dobra a cada erro', () {
    expect(UnlockThrottle.waitAfter(5), const Duration(seconds: 30));
    expect(UnlockThrottle.waitAfter(6), const Duration(minutes: 1));
    expect(UnlockThrottle.waitAfter(7), const Duration(minutes: 2));
  });

  test('a espera nunca passa de 15 minutos', () {
    expect(UnlockThrottle.waitAfter(50), const Duration(minutes: 15));
  });

  test('o tempo restante diminui com o relógio', () {
    var now = DateTime(2026, 12, 13, 10);
    final throttle = UnlockThrottle(now: () => now);
    for (var attempt = 0; attempt < 5; attempt++) {
      throttle.recordFailure();
    }

    now = now.add(const Duration(seconds: 20));

    expect(throttle.remainingWait, const Duration(seconds: 10));
  });

  test('acertar a senha zera as tentativas', () {
    final throttle = UnlockThrottle();
    for (var attempt = 0; attempt < 6; attempt++) {
      throttle.recordFailure();
    }

    throttle.recordSuccess();

    expect(throttle.failures, 0);
    expect(throttle.remainingWait, Duration.zero);
  });
}
