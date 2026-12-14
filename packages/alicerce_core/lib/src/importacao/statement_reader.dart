import 'dart:typed_data';

import 'statement_file_failure.dart';
import 'statement_reading.dart';

/// Lê o arquivo de extrato baixado do banco.
abstract interface class StatementReader {
  /// Lê [bytes], o conteúdo de [fileName] (o formato vem da extensão).
  ///
  /// [isForCreditCard] diz de que tipo é o destino: nos CSVs de cartão, os
  /// gastos costumam vir positivos; nos de conta, negativos. [invertSigns]
  /// vira o sinal de todos os valores, para quando o palpite errar.
  ///
  /// Lança [StatementFileFailure] se o arquivo for grande demais, de outro
  /// formato ou não for reconhecido. Linhas com problema não lançam: vão
  /// para [StatementReading.issues].
  StatementReading read(
    Uint8List bytes, {
    required String fileName,
    required bool isForCreditCard,
    bool invertSigns = false,
  });
}
