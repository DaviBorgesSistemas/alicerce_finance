import '../shared/money.dart';

/// Uma linha lida de um extrato (CSV ou OFX), ainda não gravada.
final class StatementEntry {
  const StatementEntry({
    required this.date,
    required this.amount,
    required this.description,
    this.externalId,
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
}
