import '../shared/money.dart';

/// A meta de independência financeira da família: os dados que ela ajusta
/// nos controles do simulador (FUT-01).
final class RetirementPlan {
  const RetirementPlan({
    this.retireAge = defaultRetireAge,
    this.lifeExpectancy = defaultLifeExpectancy,
    this.desiredIncome = Money.zero,
    this.otherIncome = Money.zero,
    this.monthlyContribution = Money.zero,
    this.realRateBp = defaultRealRateBp,
    this.referencePersonId,
  });

  /// Plano de uma família que ainda não ajustou nada.
  static const defaults = RetirementPlan();

  static const defaultRetireAge = 65;
  static const defaultLifeExpectancy = 95;

  /// 4% ao ano acima da inflação.
  static const defaultRealRateBp = 400;

  /// Limites que o banco também confere (`retirement_plans`).
  static const minRetireAge = 30;
  static const maxRetireAge = 100;
  static const minLifeExpectancy = 50;
  static const maxLifeExpectancy = 120;
  static const maxRealRateBp = 2000;

  /// Idade em que a família para de investir e começa a sacar.
  final int retireAge;

  /// Até que idade a renda precisa durar.
  final int lifeExpectancy;

  /// Renda mensal desejada na aposentadoria.
  final Money desiredIncome;

  /// Renda mensal que virá de outras fontes (aluguel, previdência pública).
  final Money otherIncome;

  /// Quanto a família investe por mês até se aposentar.
  final Money monthlyContribution;

  /// Rentabilidade real (acima da inflação) ao ano, em pontos-base: 400 = 4%.
  final int realRateBp;

  /// De quem é a idade usada na conta; `null` = ainda não escolhida.
  final String? referencePersonId;

  /// Quanto sai do patrimônio por mês depois de aposentar; nunca negativo.
  Money get monthlyWithdrawal =>
      otherIncome >= desiredIncome ? Money.zero : desiredIncome - otherIncome;

  RetirementPlan copyWith({
    int? retireAge,
    int? lifeExpectancy,
    Money? desiredIncome,
    Money? otherIncome,
    Money? monthlyContribution,
    int? realRateBp,
    String? referencePersonId,
  }) => RetirementPlan(
    retireAge: retireAge ?? this.retireAge,
    lifeExpectancy: lifeExpectancy ?? this.lifeExpectancy,
    desiredIncome: desiredIncome ?? this.desiredIncome,
    otherIncome: otherIncome ?? this.otherIncome,
    monthlyContribution: monthlyContribution ?? this.monthlyContribution,
    realRateBp: realRateBp ?? this.realRateBp,
    referencePersonId: referencePersonId ?? this.referencePersonId,
  );

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<RetirementField, String> problems() => {
    if (retireAge < minRetireAge || retireAge > maxRetireAge)
      RetirementField.retireAge:
          'Informe uma idade de aposentadoria entre $minRetireAge e '
          '$maxRetireAge anos.',
    if (lifeExpectancy < minLifeExpectancy ||
        lifeExpectancy > maxLifeExpectancy)
      RetirementField.lifeExpectancy:
          'Informe uma expectativa de vida entre $minLifeExpectancy e '
          '$maxLifeExpectancy anos.',
    if (lifeExpectancy <= retireAge)
      RetirementField.lifeExpectancy:
          'A expectativa de vida precisa ser maior que a idade de '
          'aposentadoria.',
    if (desiredIncome.isNegative)
      RetirementField.desiredIncome: 'A renda desejada não pode ser negativa.',
    if (otherIncome.isNegative)
      RetirementField.otherIncome:
          'As outras fontes de renda não podem ser negativas.',
    if (monthlyContribution.isNegative)
      RetirementField.monthlyContribution:
          'O investimento mensal não pode ser negativo.',
    if (realRateBp < 0 || realRateBp > maxRealRateBp)
      RetirementField.realRate:
          'Informe uma rentabilidade real entre 0% e '
          '${maxRealRateBp ~/ 100}% ao ano.',
  };

  bool get isValid => problems().isEmpty;

  @override
  bool operator ==(Object other) =>
      other is RetirementPlan &&
      other.retireAge == retireAge &&
      other.lifeExpectancy == lifeExpectancy &&
      other.desiredIncome == desiredIncome &&
      other.otherIncome == otherIncome &&
      other.monthlyContribution == monthlyContribution &&
      other.realRateBp == realRateBp &&
      other.referencePersonId == referencePersonId;

  @override
  int get hashCode => Object.hash(
    retireAge,
    lifeExpectancy,
    desiredIncome,
    otherIncome,
    monthlyContribution,
    realRateBp,
    referencePersonId,
  );
}

enum RetirementField {
  retireAge,
  lifeExpectancy,
  desiredIncome,
  otherIncome,
  monthlyContribution,
  realRate,
}
