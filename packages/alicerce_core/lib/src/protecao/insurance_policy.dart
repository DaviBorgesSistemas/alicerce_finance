import '../shared/money.dart';
import 'insurance_policy_draft.dart';
import 'insurance_type.dart';

/// Uma apólice de seguro da família (PRO-05).
final class InsurancePolicy {
  const InsurancePolicy({
    required this.id,
    required this.insurer,
    required this.type,
    required this.coverage,
    required this.premium,
    this.insuredPersonId,
    this.renewalDate,
  });

  final String id;

  /// Quem emite a apólice: "Porto", "SulAmérica".
  final String insurer;
  final InsuranceType type;

  /// Capital segurado: quanto a seguradora paga num sinistro.
  final Money coverage;

  /// Prêmio mensal.
  final Money premium;

  /// Quem está segurado; `null` = a família toda (ex.: seguro residencial).
  final String? insuredPersonId;

  /// Quando a apólice renova, só o dia; `null` = não informado.
  final DateTime? renewalDate;

  /// Conta na cobertura de vida de quem está segurado (PRO-04).
  bool get isLifeInsurance => type == InsuranceType.life;

  /// A renovação aparece na Agenda: precisa da data.
  bool get isInAgenda => renewalDate != null;

  /// Os dados editáveis, para abrir o formulário de edição.
  InsurancePolicyDraft toDraft() => InsurancePolicyDraft(
    insurer: insurer,
    type: type,
    coverage: coverage,
    premium: premium,
    insuredPersonId: insuredPersonId,
    renewalDate: renewalDate,
  );
}
