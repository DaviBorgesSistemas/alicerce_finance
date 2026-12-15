import '../categorias/category.dart';
import '../categorizacao/similarity_key.dart';
import '../lancamentos/payment_means.dart';
import '../lancamentos/transaction.dart';
import '../shared/month.dart';
import '../shared/search_text.dart';
import 'expected_transaction.dart';

/// Os lançamentos previstos para [month]: os que se repetiram nos dois meses
/// anteriores e ainda não apareceram nele (regra do protótipo,
/// `expectedRecurring` em `docs/prototipo/alicerce/js/store.js`).
///
/// Repetir é ter o mesmo estabelecimento, a mesma descrição e a mesma conta
/// ou cartão. Ficam de fora transferências e pagamentos de fatura, parcelas
/// (as próximas já estão lançadas), lançamentos de classificação neutra e
/// descrições genéricas de PIX ou transferência. O valor previsto é a média
/// das duas ocorrências; a data, o mesmo dia do mês da ocorrência anterior.
///
/// As listas são os lançamentos de cada mês, por data, como
/// `TransactionRepository.watchMonth` entrega; o resultado sai na mesma
/// ordem.
///
/// ```dart
/// // Internet de R$ 99,90 em outubro e R$ 109,90 em novembro, nada ainda
/// // em dezembro: previsto de -R$ 104,90 em dezembro.
/// final expected = forecastRecurring(
///   month: Month(2026, 12),
///   twoMonthsBefore: october,
///   monthBefore: november,
///   sameMonth: december,
///   categoriesById: categoriesById,
/// );
/// ```
List<ExpectedTransaction> forecastRecurring({
  required Month month,
  required List<Transaction> twoMonthsBefore,
  required List<Transaction> monthBefore,
  required List<Transaction> sameMonth,
  required Map<String, Category> categoriesById,
}) {
  bool canRecur(Transaction transaction) =>
      _canRecur(transaction, categoriesById);

  final olderByKey = <_RecurrenceKey, Transaction>{};
  for (final transaction in twoMonthsBefore.where(canRecur)) {
    olderByKey.putIfAbsent(_RecurrenceKey.of(transaction), () => transaction);
  }
  final alreadyInMonth = {
    for (final transaction in sameMonth) _RecurrenceKey.of(transaction),
  };

  final forecasted = <_RecurrenceKey>{};
  final expected = <ExpectedTransaction>[];
  for (final transaction in monthBefore.where(canRecur)) {
    final key = _RecurrenceKey.of(transaction);
    final older = olderByKey[key];
    if (older == null || alreadyInMonth.contains(key)) continue;
    // Duas compras iguais no mesmo mês viram um previsto só.
    if (!forecasted.add(key)) continue;
    expected.add(
      ExpectedTransaction(
        date: month.dayClampedToMonth(transaction.date.day),
        // Meio centavo vai para longe do zero: a primeira parte da divisão
        // fica com o centavo que sobra.
        amount: (transaction.amount + older.amount).splitInto(2).first,
        basedOn: transaction,
      ),
    );
  }
  return expected;
}

bool _canRecur(Transaction transaction, Map<String, Category> categoriesById) {
  if (transaction.isTransfer || transaction.installment != null) return false;
  if (categoriesById[transaction.categoryId]?.isNeutral ?? false) return false;
  return !SimilarityKey.isGenericDescription(
    normalizeForSearch(transaction.description),
  );
}

/// O que faz dois lançamentos de meses diferentes serem "o mesmo"
/// compromisso.
final class _RecurrenceKey {
  _RecurrenceKey.of(Transaction transaction)
    : merchant = normalizeForSearch(transaction.merchant),
      description = normalizeForSearch(transaction.description),
      means = transaction.means;

  final String merchant;
  final String description;
  final PaymentMeans means;

  @override
  bool operator ==(Object other) =>
      other is _RecurrenceKey &&
      other.merchant == merchant &&
      other.description == description &&
      other.means == means;

  @override
  int get hashCode => Object.hash(merchant, description, means);
}
