import 'investment.dart';
import 'investment_balance.dart';
import 'investment_draft.dart';
import 'investment_goal.dart';
import 'investment_movement.dart';

/// Carteira de investimentos da família. As gravações lançam
/// [ArgumentError] se o rascunho ou o movimento tiver problemas e
/// [StateError] se o ativo (ou a conta) não existir.
///
/// Toda mudança de saldo grava um ponto no histórico de saldos, no dia de
/// hoje: duas mudanças no mesmo dia ficam num ponto só, com o último saldo.
abstract interface class InvestmentRepository {
  /// Ativos não excluídos, do cadastro mais antigo ao mais novo. Emite de
  /// novo a cada mudança.
  Stream<List<Investment>> watchAll();

  /// Histórico de saldos dos ativos não excluídos. Emite de novo a cada
  /// mudança.
  Stream<List<InvestmentBalance>> watchBalanceHistory();

  /// Cadastra o ativo e devolve o id. O saldo informado abre o histórico.
  Future<String> create(InvestmentDraft draft);

  /// Grava as alterações. Se o saldo mudou, entra no histórico.
  Future<void> update(String id, InvestmentDraft draft);

  /// Troca só o objetivo (a caixa de escolha da linha da carteira).
  Future<void> changeGoal(String id, InvestmentGoal goal);

  /// "Movimentar": aporte, resgate ou novo saldo. Com
  /// [InvestmentMovement.registersTransaction], cria também o lançamento no
  /// extrato da conta, na mesma gravação.
  Future<void> registerMovement(String id, InvestmentMovement movement);

  /// Exclusão lógica: o histórico de saldos deixa de aparecer.
  Future<void> delete(String id);

  /// Desfaz a exclusão.
  Future<void> restore(String id);
}
