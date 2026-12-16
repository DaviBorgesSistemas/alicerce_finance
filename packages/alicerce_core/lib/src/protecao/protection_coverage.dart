import '../shared/money.dart';
import 'insurance_policy.dart';
import 'protection_need.dart';

/// O retrato da proteção de vida de um titular ou da família: quanto de
/// cobertura é necessário, quanto as apólices de vida já cobrem e quanto
/// falta (PRO-02, PRO-04).
///
/// ```dart
/// final family = ProtectionCoverage.of(needs: needs, policies: policies);
/// final ana = ProtectionCoverage.of(
///   needs: needs,
///   policies: policies,
///   personId: anaId,
/// );
/// ana.gap; // o que as apólices de vida da Ana ainda não cobrem
/// ```
final class ProtectionCoverage {
  const ProtectionCoverage({
    required this.education,
    required this.lifestyle,
    required this.succession,
    required this.currentCover,
  });

  /// Soma as necessidades e as apólices de vida. Com [personId], só as dele;
  /// sem, a família toda (inclusive apólices de vida sem segurado definido).
  factory ProtectionCoverage.of({
    required Iterable<ProtectionNeed> needs,
    required Iterable<InsurancePolicy> policies,
    String? personId,
  }) {
    bool isInScope(String? ownerId) => personId == null || ownerId == personId;
    final scopedNeeds = needs.where((need) => isInScope(need.personId));
    final lifePolicies = policies.where(
      (policy) => policy.isLifeInsurance && isInScope(policy.insuredPersonId),
    );
    return ProtectionCoverage(
      education: Money.sum(scopedNeeds.map((need) => need.education)),
      lifestyle: Money.sum(scopedNeeds.map((need) => need.lifestyle)),
      succession: Money.sum(scopedNeeds.map((need) => need.succession)),
      currentCover: Money.sum(lifePolicies.map((policy) => policy.coverage)),
    );
  }

  final Money education;
  final Money lifestyle;
  final Money succession;

  /// Capital das apólices de vida.
  final Money currentCover;

  /// Cobertura necessária no total.
  Money get needed => education + lifestyle + succession;

  /// O que falta cobrir; nunca negativo.
  Money get gap => currentCover >= needed ? Money.zero : needed - currentCover;

  /// Quanto da cobertura atual cai em cada bloco (PRO-06).
  ///
  /// As apólices não dizem a que bloco servem; por isso o capital preenche os
  /// blocos em ordem de prioridade: primeiro educação (os dependentes não
  /// podem ficar sem), depois padrão de vida e por último sucessão. O que
  /// sobra de um bloco passa para o seguinte.
  ///
  /// ```dart
  /// // Necessário: 100 mil de educação e 200 mil de padrão de vida;
  /// // apólices de 150 mil: educação 100 mil, padrão de vida 50 mil.
  /// ```
  ({Money education, Money lifestyle, Money succession}) get coveredByBlock {
    var remaining = currentCover;
    Money takeUpTo(Money blockNeed) {
      final covered = remaining >= blockNeed ? blockNeed : remaining;
      remaining -= covered;
      return covered;
    }

    return (
      education: takeUpTo(education),
      lifestyle: takeUpTo(lifestyle),
      succession: takeUpTo(succession),
    );
  }

  /// Nada foi configurado ainda: não há o que comparar.
  bool get hasNoNeed => !needed.isPositive;

  /// Quanto da necessidade já está coberto, de 0 a 1; 0 sem necessidade.
  double get coveredRatio {
    if (hasNoNeed) return 0;
    final ratio = currentCover.cents / needed.cents;
    return ratio > 1 ? 1 : ratio;
  }
}
