import 'dart:convert';
import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:crypto/crypto.dart';

import 'csv_reader.dart';
import 'ofx_reader.dart';
import 'spreadsheet_reader.dart';

/// Tamanho máximo do arquivo de extrato (docs/arquitetura/05-seguranca.md).
const maxStatementBytes = 10 * 1024 * 1024;

/// [StatementReader] para arquivos CSV, OFX e a planilha `.xlsx` do Financeiro. O arquivo é tratado como texto
/// não confiável: tem limite de tamanho e nada nele é executado.
final class FileStatementReader implements StatementReader {
  const FileStatementReader();

  @override
  StatementReading read(
    Uint8List bytes, {
    required String fileName,
    required bool isForCreditCard,
    bool invertSigns = false,
  }) {
    if (bytes.length > maxStatementBytes) {
      throw const StatementFileTooLarge(
        limitMegabytes: maxStatementBytes ~/ (1024 * 1024),
      );
    }
    final extension = _extensionOf(fileName);
    if (extension == 'csv') {
      return readCsvStatement(
        _decodeText(bytes),
        isForCreditCard: isForCreditCard,
        invertSigns: invertSigns,
      );
    }
    if (extension == 'ofx' || extension == 'qfx') {
      return readOfxStatement(_decodeText(bytes), invertSigns: invertSigns);
    }
    if (extension == 'xlsx') {
      return readSpreadsheetStatement(bytes, invertSigns: invertSigns);
    }
    throw StatementFileNotSupported(fileName);
  }
}

/// Impressão digital do conteúdo do arquivo, para avisar que ele já foi
/// importado (`import_batches.file_sha256`).
String statementFileSha256(Uint8List bytes) => sha256.convert(bytes).toString();

/// UTF-8 (com ou sem BOM); se não for, Latin-1, comum em arquivos antigos
/// dos bancos.
String _decodeText(Uint8List bytes) {
  try {
    final text = utf8.decode(bytes);
    return text.startsWith('﻿') ? text.substring(1) : text;
  } on FormatException {
    return latin1.decode(bytes);
  }
}

String _extensionOf(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
}
