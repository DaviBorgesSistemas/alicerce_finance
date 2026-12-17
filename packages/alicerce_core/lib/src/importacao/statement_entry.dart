import '../shared/money.dart';
import 'statement_account_hint.dart';

/// Uma linha lida de um extrato (CSV ou OFX), ainda não gravada.
final class StatementEntry {
  const StatementEntry({
    required this.date,
    required this.amount,
    required this.description,
    this.externalId,
    this.merchant = '',
    this.tagName,
    this.classificationName,
    this.categoryName,
    this.accountHint,
  });

  /// Dia do lançamento, sem hora.
  final DateTime date;

  /// Negativo = saída, positivo = entrada. Nunca zero.
  final Money amount;

  /// O texto do banco, já sem espaços repetidos ("PADARIA PAO QUENTE").
  final String description;

  /// Identificador dado pelo banco (FITID do OFX, coluna "Identificador"
  /// do CSV do Nubank); `null` se o arquivo não traz.
  final String? externalId;

  /// Estabelecimento, quando o arquivo separa dele a descrição (a planilha
  /// separa; extratos de banco, não).
  final String merchant;

  /// Tag escrita no arquivo (a planilha tem uma coluna "Tag").
  final String? tagName;

  /// Classificação e categoria escritas no arquivo, com os nomes que o
  /// usuário deu a elas. Vão para [matchCategoryByName] na hora de gravar; o
  /// que não bater fica sem categoria. Extratos de banco não trazem.
  final String? classificationName;
  final String? categoryName;

  /// A conta que o arquivo cita para este lançamento; `null` se não cita.
  final StatementAccountHint? accountHint;
}
