import 'dart:convert';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:crypto/crypto.dart';

/// A "digital" de cada lançamento do extrato, na ordem de [entries], para
/// reconhecer um lançamento já importado (`transactions.dedup_hash`).
///
/// É o sha256 de data, valor em centavos e descrição normalizada. Compras
/// idênticas no mesmo dia (dois cafés de R$ 5,00) recebem a posição da
/// repetição no arquivo, para não serem tomadas por duplicadas entre si; no
/// arquivo seguinte, que repete as mesmas compras, elas ganham as mesmas
/// digitais e são reconhecidas.
List<String> statementDedupHashes(List<StatementEntry> entries) {
  final occurrences = <String, int>{};
  return [
    for (final entry in entries)
      _hashOf(
        _baseKeyOf(entry),
        occurrences.update(
          _baseKeyOf(entry),
          (count) => count + 1,
          ifAbsent: () => 1,
        ),
      ),
  ];
}

String _baseKeyOf(StatementEntry entry) =>
    '${toStoredDate(entry.date)}|${entry.amount.cents}|'
    '${normalizeForSearch(entry.description)}';

String _hashOf(String baseKey, int occurrence) =>
    sha256.convert(utf8.encode('$baseKey|$occurrence')).toString();
