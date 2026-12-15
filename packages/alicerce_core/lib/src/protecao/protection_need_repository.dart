import 'protection_need.dart';

/// A necessidade de cobertura de cada titular (uma por pessoa).
abstract interface class ProtectionNeedRepository {
  /// As necessidades já configuradas; quem nunca configurou não aparece (use
  /// [ProtectionNeed.empty]). Emite de novo a cada mudança.
  Stream<List<ProtectionNeed>> watchAll();

  /// Grava a necessidade da pessoa (cria na primeira vez, depois atualiza).
  /// Lança [ArgumentError] se ela tiver problemas e [StateError] se a pessoa
  /// não existir.
  Future<void> save(ProtectionNeed need);
}
