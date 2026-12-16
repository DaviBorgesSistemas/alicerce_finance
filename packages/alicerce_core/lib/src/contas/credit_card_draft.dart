import '../shared/hex_color.dart';
import '../shared/money.dart';
import 'credit_card_variant.dart';
import 'statement_cycle.dart';

/// O que a família preenche ao cadastrar ou editar um cartão.
///
/// Dias que não puderam ser lidos do texto chegam como `null` e aparecem
/// em [problems].
final class CreditCardDraft {
  CreditCardDraft({
    required String name,
    required String lastFourDigits,
    required this.closingDay,
    required this.dueDay,
    required this.colorHex,
    this.limit = Money.zero,
    this.ownerPersonId,
    this.paymentAccountId,
    this.variant,
  }) : name = name.trim(),
       lastFourDigits = lastFourDigits.trim();

  final String name;
  final String lastFourDigits;
  final int? closingDay;
  final int? dueDay;
  final String colorHex;
  final Money limit;
  final String? ownerPersonId;
  final String? paymentAccountId;
  final CreditCardVariant? variant;

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<CreditCardField, String> problems() => {
    if (name.isEmpty) CreditCardField.name: 'Dê um nome ao cartão.',
    if (!_fourDigits.hasMatch(lastFourDigits))
      CreditCardField.lastFourDigits: 'Informe os 4 últimos números.',
    if (limit.isNegative)
      CreditCardField.limit: 'O limite não pode ser negativo.',
    if (!_isDayOfMonth(closingDay))
      CreditCardField.closingDay: 'Use um dia entre 1 e 31.',
    if (!_isDayOfMonth(dueDay))
      CreditCardField.dueDay: 'Use um dia entre 1 e 31.',
    if (!isHexColor(colorHex)) CreditCardField.color: 'Escolha uma cor.',
  };

  bool get isValid => problems().isEmpty;

  /// Fechamento e vencimento. Só chame com o rascunho válido.
  BillingDays get billingDays {
    if (!isValid) throw StateError('Rascunho do cartão com problemas');
    return BillingDays(closingDay: closingDay!, dueDay: dueDay!);
  }

  static final _fourDigits = RegExp(r'^\d{4}$');

  static bool _isDayOfMonth(int? day) => day != null && day >= 1 && day <= 31;
}

enum CreditCardField { name, lastFourDigits, limit, closingDay, dueDay, color }
