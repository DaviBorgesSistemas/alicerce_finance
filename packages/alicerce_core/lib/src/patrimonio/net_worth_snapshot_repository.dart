import 'net_worth_snapshot.dart';

/// As fotografias mensais do patrimônio (uma por mês).
abstract interface class NetWorthSnapshotRepository {
  /// Todas as fotografias, do mês mais antigo ao mais novo. Emite de novo a
  /// cada mudança.
  Stream<List<NetWorthSnapshot>> watchAll();

  /// Grava a fotografia do mês de [snapshot]; se o mês já tinha uma, a nova
  /// a substitui (a última gravação do mês vale). Não grava nada se o mês já
  /// tem exatamente estes valores.
  Future<void> record(NetWorthSnapshot snapshot);
}
