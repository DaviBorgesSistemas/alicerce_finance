/// Quais dicas de primeiro uso o usuário já dispensou neste computador.
///
/// Uma dica é identificada por um texto estável (ex.: `lancamentos`): o id
/// nunca muda, mesmo que o texto da dica mude.
abstract interface class FirstUseTipsRepository {
  /// Os ids das dicas dispensadas, e de novo a cada mudança.
  Stream<Set<String>> watchDismissedTipIds();

  /// Anota que [tipId] foi dispensada e não deve aparecer de novo.
  Future<void> dismiss(String tipId);

  /// Esquece as dispensas: todas as dicas voltam a aparecer.
  Future<void> showAllAgain();
}
