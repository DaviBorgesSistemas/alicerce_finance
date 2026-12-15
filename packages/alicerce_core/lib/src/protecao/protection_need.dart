import '../shared/money.dart';

/// Quanto de cobertura de vida um titular precisa deixar para a família
/// (PRO-02): educação dos dependentes, reposição da renda por alguns anos e
/// custos de sucessão.
///
/// ```dart
/// final need = ProtectionNeed(
///   personId: ana.id,
///   education: Money.fromCents(8000000),
///   lifestyleMonthly: Money.fromCents(600000),
///   lifestyleYears: 5,
///   succession: Money.fromCents(3000000),
/// );
/// need.lifestyle; // R$ 360.000,00 (6.000 × 12 × 5)
/// need.total; // R$ 470.000,00
/// ```
final class ProtectionNeed {
  const ProtectionNeed({
    required this.personId,
    this.education = Money.zero,
    this.lifestyleMonthly = Money.zero,
    this.lifestyleYears = 0,
    this.succession = Money.zero,
  });

  /// A necessidade de quem ainda não configurou nada: tudo zerado.
  const ProtectionNeed.empty(String personId) : this(personId: personId);

  /// Maior número de anos de reposição de renda que o banco aceita.
  static const maxLifestyleYears = 60;

  /// Parte do patrimônio que costuma ir para ITCMD, inventário e honorários
  /// (15%, em pontos-base), usada na sugestão de sucessão (PRO-03).
  static const successionShareBp = 1500;

  final String personId;

  /// Custo de formar os dependentes.
  final Money education;

  /// Renda mensal a repor.
  final Money lifestyleMonthly;

  /// Por quantos anos repor a renda.
  final int lifestyleYears;

  /// ITCMD, inventário e honorários.
  final Money succession;

  /// Padrão de vida: renda mensal × 12 × anos de reposição.
  Money get lifestyle => lifestyleMonthly * (12 * lifestyleYears);

  /// Cobertura necessária no total.
  Money get total => education + lifestyle + succession;

  /// Sugestão de custos de sucessão para um titular: 15% do patrimônio
  /// dividido entre os titulares. Zero sem ativos ou sem titulares.
  static Money suggestedSuccession({
    required Money assets,
    required int holderCount,
  }) {
    if (!assets.isPositive || holderCount < 1) return Money.zero;
    return assets.percentage(successionShareBp).dividedBy(holderCount);
  }

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<ProtectionNeedField, String> problems() => {
    if (education.isNegative)
      ProtectionNeedField.education: 'O valor não pode ser negativo.',
    if (lifestyleMonthly.isNegative)
      ProtectionNeedField.lifestyleMonthly: 'A renda não pode ser negativa.',
    if (lifestyleYears < 0 || lifestyleYears > maxLifestyleYears)
      ProtectionNeedField.lifestyleYears:
          'Informe de 0 a $maxLifestyleYears anos.',
    if (succession.isNegative)
      ProtectionNeedField.succession: 'O valor não pode ser negativo.',
  };

  ProtectionNeed copyWith({
    Money? education,
    Money? lifestyleMonthly,
    int? lifestyleYears,
    Money? succession,
  }) => ProtectionNeed(
    personId: personId,
    education: education ?? this.education,
    lifestyleMonthly: lifestyleMonthly ?? this.lifestyleMonthly,
    lifestyleYears: lifestyleYears ?? this.lifestyleYears,
    succession: succession ?? this.succession,
  );
}

enum ProtectionNeedField {
  education,
  lifestyleMonthly,
  lifestyleYears,
  succession,
}
