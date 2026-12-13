/// Relógio das gravações sincronizáveis (ADR 0009).
///
/// Os relógios de computadores diferentes nunca batem. Para que uma
/// gravação nova nunca perca para uma antiga só porque o relógio deste
/// computador está atrasado, cada instante entregue é
/// `max(agora, maior instante já visto + 1 ms)`: nunca anda para trás e
/// nunca repete.
final class SyncClock {
  SyncClock({DateTime Function()? now, DateTime? latestSeen})
    : _now = now ?? DateTime.now,
      _latest = latestSeen?.toUtc() ?? DateTime.utc(1970);

  final DateTime Function() _now;
  DateTime _latest;

  /// Instante para a próxima gravação, em UTC e com precisão de milissegundo.
  DateTime tick() {
    final now = _truncateToMillisecond(_now().toUtc());
    final afterLatest = _latest.add(const Duration(milliseconds: 1));
    _latest = now.isAfter(_latest) ? now : afterLatest;
    return _latest;
  }

  /// Registra um instante vindo de fora (lote de outro computador, ou o
  /// maior `updated_at` do banco ao abrir), para os próximos ficarem depois.
  void observe(DateTime instant) {
    final utc = _truncateToMillisecond(instant.toUtc());
    if (utc.isAfter(_latest)) _latest = utc;
  }

  static DateTime _truncateToMillisecond(DateTime utc) =>
      DateTime.fromMillisecondsSinceEpoch(
        utc.millisecondsSinceEpoch,
        isUtc: true,
      );
}
