import 'dart:typed_data';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../backup/backup_files.dart';

/// O arquivo de extrato escolhido pelo usuário, já lido.
final class PickedStatementFile {
  const PickedStatementFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Pede o arquivo ao usuário. Devolve `null` se ele cancelar. Lança
/// [StatementFileTooLarge] se o arquivo passar do limite, sem ler o conteúdo.
typedef StatementFilePicker = Future<PickedStatementFile?> Function();

/// Os testes de tela trocam por um seletor que devolve um arquivo pronto.
final statementFilePickerProvider = Provider<StatementFilePicker>(
  (_) => pickStatementFileFromDisk,
);

const _bytesPerMegabyte = 1024 * 1024;

Future<PickedStatementFile?> pickStatementFileFromDisk() async {
  const statements = XTypeGroup(
    label: 'Extratos (CSV, OFX) e planilha do Financeiro (XLSX)',
    extensions: ['csv', 'ofx', 'qfx', 'xlsx'],
  );
  final file = await openFile(acceptedTypeGroups: acceptedTypesFor(statements));
  if (file == null) return null;
  if (await file.length() > maxStatementBytes) {
    throw const StatementFileTooLarge(
      limitMegabytes: maxStatementBytes ~/ _bytesPerMegabyte,
    );
  }
  return PickedStatementFile(name: file.name, bytes: await file.readAsBytes());
}
