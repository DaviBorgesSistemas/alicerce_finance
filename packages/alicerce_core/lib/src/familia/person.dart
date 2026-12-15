/// Alguém da família: titular (adulto que cuida das finanças) ou dependente.
final class Person {
  const Person({
    required this.id,
    required this.name,
    required this.kind,
    this.birthDate,
  });

  final String id;
  final String name;
  final PersonKind kind;

  /// Data de nascimento, só o dia; `null` = não informada.
  final DateTime? birthDate;

  bool get isHolder => kind == PersonKind.holder;

  /// Idade em anos completos em [today]; `null` se a data de nascimento não
  /// foi informada.
  int? ageOn(DateTime today) {
    final birth = birthDate;
    if (birth == null) return null;
    final hadBirthdayThisYear =
        today.month > birth.month ||
        (today.month == birth.month && today.day >= birth.day);
    return today.year - birth.year - (hadBirthdayThisYear ? 0 : 1);
  }

  /// Maior idade que a data de nascimento pode indicar.
  static const maxAgeYears = 120;

  /// Por que [birthDate] não serve, em texto pronto para a tela; `null` se
  /// serve.
  static String? birthDateProblem(DateTime birthDate, DateTime today) {
    if (birthDate.isAfter(today)) {
      return 'A data de nascimento não pode estar no futuro.';
    }
    final oldest = DateTime(today.year - maxAgeYears, today.month, today.day);
    if (birthDate.isBefore(oldest)) {
      return 'Confira a data de nascimento: a idade passa de $maxAgeYears '
          'anos.';
    }
    return null;
  }
}

enum PersonKind { holder, dependent }
