import 'package:alicerce_core/alicerce_core.dart';

/// Para que tipo de destino o perfil vale.
enum CsvTarget { account, creditCard }

/// Em qual sinal o arquivo traz os gastos.
enum ExpenseSign { negative, positive }

/// Como o arquivo traz o valor: uma coluna, ou duas (entrada e saída).
sealed class CsvAmountLayout {
  const CsvAmountLayout();
}

final class SingleAmountColumn extends CsvAmountLayout {
  const SingleAmountColumn(this.headers);

  final List<String> headers;
}

final class SplitAmountColumns extends CsvAmountLayout {
  const SplitAmountColumns({
    required this.incomeHeaders,
    required this.expenseHeaders,
  });

  final List<String> incomeHeaders;
  final List<String> expenseHeaders;
}

/// A "receita de leitura" do CSV de um banco: como se chamam as colunas e em
/// que sinal vêm os gastos.
///
/// Os nomes das colunas ficam na forma de [normalizeHeader] (minúsculas, sem
/// acento nem pontuação), então "Descrição" e "descricao" são iguais.
final class CsvProfile {
  const CsvProfile({
    required this.name,
    required this.target,
    required this.dateHeaders,
    required this.descriptionHeaderGroups,
    required this.amountLayout,
    required this.expenseSign,
    this.idHeaders = const [],
  });

  /// "Nubank (conta)": aparece na prévia, para o usuário conferir.
  final String name;
  final CsvTarget target;
  final List<String> dateHeaders;

  /// Cada grupo é uma coluna da descrição (pelos nomes que ela pode ter);
  /// os textos das colunas são juntados, como "Título - Descrição" do C6.
  final List<List<String>> descriptionHeaderGroups;
  final CsvAmountLayout amountLayout;
  final ExpenseSign expenseSign;
  final List<String> idHeaders;

  /// Procura as colunas do perfil na linha de cabeçalho [headerRow] (já
  /// normalizada). Devolve `null` se faltar alguma coluna obrigatória.
  CsvColumns? findColumns(List<String> headerRow) {
    final date = _indexOfAny(headerRow, dateHeaders);
    if (date == null) return null;
    final descriptions = <int>[];
    for (final group in descriptionHeaderGroups) {
      final index = _indexOfAny(headerRow, group);
      if (index != null) descriptions.add(index);
    }
    if (descriptions.isEmpty) return null;

    final int? amount;
    final int? income;
    final int? expense;
    switch (amountLayout) {
      case SingleAmountColumn(:final headers):
        amount = _indexOfAny(headerRow, headers);
        income = null;
        expense = null;
        if (amount == null) return null;
      case SplitAmountColumns(:final incomeHeaders, :final expenseHeaders):
        amount = null;
        income = _indexOfAny(headerRow, incomeHeaders);
        expense = _indexOfAny(headerRow, expenseHeaders);
        if (income == null || expense == null) return null;
    }
    return CsvColumns(
      date: date,
      descriptions: descriptions,
      amount: amount,
      income: income,
      expense: expense,
      id: _indexOfAny(headerRow, idHeaders),
    );
  }

  static int? _indexOfAny(List<String> headerRow, List<String> names) {
    for (final name in names) {
      final index = headerRow.indexOf(name);
      if (index != -1) return index;
    }
    return null;
  }
}

/// Posição de cada coluna do perfil no arquivo.
final class CsvColumns {
  const CsvColumns({
    required this.date,
    required this.descriptions,
    required this.amount,
    required this.income,
    required this.expense,
    required this.id,
  });

  final int date;
  final List<int> descriptions;
  final int? amount;
  final int? income;
  final int? expense;
  final int? id;
}

/// Minúsculas, sem acento e sem pontuação: "Saída(R$)" vira "saida r".
String normalizeHeader(String header) =>
    normalizeForSearch(header).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

const _dateNames = [
  'data',
  'date',
  'data lancamento',
  'data de compra',
  'data da compra',
  'data da transacao',
  'data movimentacao',
];
const _descriptionNames = [
  'descricao',
  'historico',
  'lancamento',
  'title',
  'titulo',
  'estabelecimento',
  'detalhes',
  'memo',
];
const _amountNames = ['valor', 'amount', 'valor r', 'valor em r'];
const _idNames = ['identificador', 'id', 'fitid'];

/// Perfis conhecidos, do mais específico para o mais genérico: o primeiro
/// que reconhece o cabeçalho vale.
///
/// Os de banco foram escritos a partir do formato que cada banco costuma
/// exportar. Se um banco mudar o arquivo, é aqui que se ajusta.
const csvProfiles = [
  CsvProfile(
    name: 'Nubank (conta)',
    target: CsvTarget.account,
    dateHeaders: ['data'],
    descriptionHeaderGroups: [
      ['descricao'],
    ],
    amountLayout: SingleAmountColumn(['valor']),
    expenseSign: ExpenseSign.negative,
    idHeaders: ['identificador'],
  ),
  CsvProfile(
    name: 'Nubank (cartão)',
    target: CsvTarget.creditCard,
    dateHeaders: ['date'],
    descriptionHeaderGroups: [
      ['title'],
    ],
    amountLayout: SingleAmountColumn(['amount']),
    expenseSign: ExpenseSign.positive,
  ),
  CsvProfile(
    name: 'C6 Bank (conta)',
    target: CsvTarget.account,
    dateHeaders: ['data lancamento'],
    descriptionHeaderGroups: [
      ['titulo'],
      ['descricao'],
    ],
    amountLayout: SplitAmountColumns(
      incomeHeaders: ['entrada r'],
      expenseHeaders: ['saida r'],
    ),
    expenseSign: ExpenseSign.negative,
  ),
  CsvProfile(
    name: 'C6 Bank (cartão)',
    target: CsvTarget.creditCard,
    dateHeaders: ['data de compra'],
    descriptionHeaderGroups: [
      ['descricao'],
    ],
    amountLayout: SingleAmountColumn(['valor em r']),
    expenseSign: ExpenseSign.positive,
  ),
  CsvProfile(
    name: 'Santander (conta)',
    target: CsvTarget.account,
    dateHeaders: ['data'],
    descriptionHeaderGroups: [
      ['historico', 'descricao'],
    ],
    amountLayout: SingleAmountColumn(['valor']),
    expenseSign: ExpenseSign.negative,
  ),
  CsvProfile(
    name: 'Santander (cartão)',
    target: CsvTarget.creditCard,
    dateHeaders: ['data'],
    descriptionHeaderGroups: [
      ['descricao', 'historico'],
    ],
    amountLayout: SingleAmountColumn(['valor']),
    expenseSign: ExpenseSign.positive,
  ),
  CsvProfile(
    name: 'CSV genérico (conta)',
    target: CsvTarget.account,
    dateHeaders: _dateNames,
    descriptionHeaderGroups: [_descriptionNames],
    amountLayout: SingleAmountColumn(_amountNames),
    expenseSign: ExpenseSign.negative,
    idHeaders: _idNames,
  ),
  CsvProfile(
    name: 'CSV genérico (cartão)',
    target: CsvTarget.creditCard,
    dateHeaders: _dateNames,
    descriptionHeaderGroups: [_descriptionNames],
    amountLayout: SingleAmountColumn(_amountNames),
    expenseSign: ExpenseSign.positive,
    idHeaders: _idNames,
  ),
];
