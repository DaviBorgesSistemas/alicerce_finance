/// Faixa de uma nota de saúde financeira de 0 a 100 (SAU-02). A tela dá o
/// nome e a cor de cada faixa.
enum HealthZone {
  /// 0 a 24.
  critical,

  /// 25 a 44.
  atRisk,

  /// 45 a 64.
  attention,

  /// 65 a 84.
  healthy,

  /// 85 a 100.
  excellent;

  static HealthZone of(int score) {
    if (score < 25) return critical;
    if (score < 45) return atRisk;
    if (score < 65) return attention;
    if (score < 85) return healthy;
    return excellent;
  }
}
