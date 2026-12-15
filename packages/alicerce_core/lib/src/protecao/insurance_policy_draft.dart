import '../shared/money.dart';
import '../shared/stored_date.dart';
import 'insurance_type.dart';

/// O que a família preenche ao cadastrar ou editar uma apólice, já limpo
/// (sem espaços sobrando).
final class InsurancePolicyDraft {
  InsurancePolicyDraft({
    required String insurer,
    this.type = InsuranceType.life,
    this.coverage = Money.zero,
    this.premium = Money.zero,
    this.insuredPersonId,
    DateTime? renewalDate,
  }) : insurer = insurer.trim(),
       renewalDate = renewalDate == null ? null : dateOnly(renewalDate);

  final String insurer;
  final InsuranceType type;

  /// Capital segurado.
  final Money coverage;

  /// Prêmio mensal.
  final Money premium;

  /// Quem está segurado; `null` = a família toda.
  final String? insuredPersonId;

  /// Quando a apólice renova; `null` = não informado, e ela não aparece na
  /// Agenda.
  final DateTime? renewalDate;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<InsurancePolicyField, String> problems() => {
    if (insurer.isEmpty) InsurancePolicyField.insurer: 'Informe a seguradora.',
    if (coverage.isNegative)
      InsurancePolicyField.coverage:
          'O capital segurado não pode ser negativo.',
    if (premium.isNegative)
      InsurancePolicyField.premium: 'O prêmio não pode ser negativo.',
  };

  bool get isValid => problems().isEmpty;
}

enum InsurancePolicyField { insurer, coverage, premium }
