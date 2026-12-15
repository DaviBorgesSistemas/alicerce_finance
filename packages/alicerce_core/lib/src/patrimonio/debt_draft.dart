import '../shared/money.dart';
import 'debt_type.dart';

/// O que a família preenche ao cadastrar ou editar um financiamento ou uma
/// dívida, já limpo (sem espaços sobrando).
final class DebtDraft {
  DebtDraft({
    required String name,
    this.type = DebtType.financing,
    String institution = '',
    this.balance = Money.zero,
    this.installment = Money.zero,
    this.remainingInstallments,
    this.dueDay,
  }) : name = name.trim(),
       institution = institution.trim();

  final String name;
  final DebtType type;

  /// Quem emprestou: banco, financeira, pessoa.
  final String institution;

  /// Quanto falta pagar.
  final Money balance;

  /// Valor de cada parcela.
  final Money installment;

  /// Quantas parcelas faltam; `null` = não informado.
  final int? remainingInstallments;

  /// Dia do mês em que a parcela vence (1 a 31); `null` = não informado, e a
  /// parcela não aparece na Agenda.
  final int? dueDay;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<DebtField, String> problems() => {
    if (name.isEmpty) DebtField.name: 'Descreva a dívida.',
    if (balance.isNegative) DebtField.balance: 'O saldo não pode ser negativo.',
    if (installment.isNegative)
      DebtField.installment: 'A parcela não pode ser negativa.',
    if (remainingInstallments case final remaining? when remaining < 0)
      DebtField.remainingInstallments:
          'As parcelas restantes não podem ser negativas.',
    if (dueDay case final day? when day < 1 || day > 31)
      DebtField.dueDay: 'Informe um dia de 1 a 31.',
  };

  bool get isValid => problems().isEmpty;
}

enum DebtField { name, balance, installment, remainingInstallments, dueDay }
