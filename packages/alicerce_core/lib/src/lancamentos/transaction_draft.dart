import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import '../shared/stored_date.dart';
import 'payment_means.dart';
import 'payment_method.dart';

/// O que a família preenche ao lançar ou editar, já limpo (sem espaços
/// sobrando, tags sem repetição).
///
/// O valor é digitado sempre positivo; o sinal vem de [direction]. Valor e
/// data que não puderam ser lidos chegam como `null` e aparecem em
/// [problems].
final class TransactionDraft {
  TransactionDraft({
    required this.direction,
    required this.amount,
    required DateTime? date,
    required this.means,
    this.categoryId,
    this.subcategoryId,
    String merchant = '',
    String description = '',
    String notes = '',
    this.paymentMethod,
    this.personId,
    Iterable<String> tags = const [],
    this.installmentCount = 1,
    this.statementMonth,
  }) : date = date == null ? null : dateOnly(date),
       merchant = merchant.trim(),
       description = description.trim(),
       notes = notes.trim().isEmpty ? null : notes.trim(),
       tags = normalizeTags(tags);

  /// Uma compra parcelada tem no máximo este número de parcelas.
  static const maxInstallments = 48;

  final TransactionDirection direction;

  /// Valor digitado, positivo. Para uma compra parcelada, o total da compra.
  final Money? amount;
  final DateTime? date;
  final PaymentMeans? means;
  final String? categoryId;
  final String? subcategoryId;
  final String merchant;
  final String description;
  final String? notes;
  final PaymentMethod? paymentMethod;
  final String? personId;
  final List<String> tags;

  /// Em quantas parcelas a compra é dividida (1 = à vista). Só vale ao
  /// criar; ao editar, cada parcela é um lançamento.
  final int installmentCount;

  /// Fatura escolhida à mão para um lançamento de cartão (ex.: o banco pôs a
  /// compra na fatura seguinte). `null` = a fatura sai da data da compra e
  /// dos dias do cartão. Numa compra parcelada vale para a 1ª parcela e as
  /// outras vêm nos meses seguintes. Ignorado em conta.
  final Month? statementMonth;

  /// Valor com o sinal do lançamento: saída negativa, entrada positiva.
  /// Só chame com o rascunho válido.
  Money get signedAmount {
    if (!isValid) throw StateError('Rascunho do lançamento com problemas');
    final positive = amount!.abs();
    return direction == TransactionDirection.expense ? -positive : positive;
  }

  bool get isInstallmentPurchase => installmentCount > 1;

  /// O mesmo rascunho em outra data (ex.: ao duplicar um lançamento).
  TransactionDraft withDate(DateTime date) => TransactionDraft(
    direction: direction,
    amount: amount,
    date: date,
    means: means,
    categoryId: categoryId,
    subcategoryId: subcategoryId,
    merchant: merchant,
    description: description,
    notes: notes ?? '',
    paymentMethod: paymentMethod,
    personId: personId,
    tags: tags,
    installmentCount: installmentCount,
  );

  /// Problemas que impedem salvar, por campo, prontos para a tela.
  /// Vazio = pode salvar.
  Map<TransactionField, String> problems() => {
    if (amount == null || !amount!.isPositive)
      TransactionField.amount: 'Informe um valor maior que zero.',
    if (date == null)
      TransactionField.date: 'Informe a data no formato 13/12/2026.',
    if (means == null) TransactionField.means: 'Escolha a conta ou o cartão.',
    if (merchant.isEmpty && description.isEmpty)
      TransactionField.text: 'Informe o estabelecimento ou a descrição.',
    TransactionField.installments: ?_installmentProblem(),
  };

  bool get isValid => problems().isEmpty;

  String? _installmentProblem() {
    if (installmentCount < 1 || installmentCount > maxInstallments) {
      return 'Use de 1 a $maxInstallments parcelas.';
    }
    final isCardPurchase =
        means is CardMeans && direction == TransactionDirection.expense;
    if (isInstallmentPurchase && !isCardPurchase) {
      return 'Só compras no cartão são parceladas.';
    }
    return null;
  }

  /// Tags sem espaços sobrando, sem vazias e sem repetir (maiúsculas e
  /// acentos não diferenciam), em ordem alfabética.
  static List<String> normalizeTags(Iterable<String> tags) {
    final bySearchKey = <String, String>{};
    for (final tag in tags) {
      final trimmed = tag.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (trimmed.isEmpty) continue;
      bySearchKey.putIfAbsent(normalizeForSearch(trimmed), () => trimmed);
    }
    final keys = bySearchKey.keys.toList()..sort();
    return [for (final key in keys) bySearchKey[key]!];
  }
}

enum TransactionDirection { expense, income }

enum TransactionField { amount, date, means, text, installments }
