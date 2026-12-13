/// Espera crescente depois de tentativas erradas de senha
/// (docs/arquitetura/05-seguranca.md, 5.1).
///
/// As primeiras [freeAttempts] erradas não esperam nada; a partir daí a
/// espera começa em [firstWait] e dobra a cada erro, até [longestWait].
final class UnlockThrottle {
  UnlockThrottle({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const freeAttempts = 5;
  static const firstWait = Duration(seconds: 30);
  static const longestWait = Duration(minutes: 15);

  final DateTime Function() _now;
  int _failures = 0;
  DateTime? _blockedUntil;

  int get failures => _failures;

  /// Quanto falta para poder tentar de novo ([Duration.zero] = pode tentar).
  Duration get remainingWait {
    final blockedUntil = _blockedUntil;
    if (blockedUntil == null) return Duration.zero;
    final remaining = blockedUntil.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  void recordFailure() {
    _failures++;
    final wait = waitAfter(_failures);
    _blockedUntil = wait == Duration.zero ? null : _now().add(wait);
  }

  void recordSuccess() {
    _failures = 0;
    _blockedUntil = null;
  }

  /// Espera imposta depois de [failures] tentativas erradas seguidas.
  static Duration waitAfter(int failures) {
    if (failures < freeAttempts) return Duration.zero;
    final doublings = failures - freeAttempts;
    final wait = firstWait * (1 << doublings.clamp(0, 10));
    return wait > longestWait ? longestWait : wait;
  }
}
