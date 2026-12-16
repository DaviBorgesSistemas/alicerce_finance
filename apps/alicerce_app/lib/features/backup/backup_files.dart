import 'dart:convert';
import 'dart:io';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onde os arquivos de backup e de exportação são gravados e lidos: o disco
/// do computador. Os testes de tela trocam por uma versão em memória.
abstract interface class BackupFiles {
  /// Pergunta onde salvar e grava [content]. Devolve o caminho escolhido, ou
  /// `null` se o usuário cancelar.
  Future<String?> saveText({
    required String suggestedName,
    required String content,
    required XTypeGroup type,
  });

  /// Pede o arquivo de backup e devolve o texto dele, ou `null` se o usuário
  /// cancelar. Lança [BackupTooLarge] se o arquivo passar do limite, sem
  /// ler o conteúdo, e [UnreadableBackup] se não for texto.
  Future<String?> pickBackupText();

  /// Pede uma pasta e devolve o caminho dela, ou `null` se o usuário cancelar.
  Future<String?> pickFolder();

  /// Grava [content] em [folder] com o nome [fileName], sem perguntar nada
  /// (cópia automática). A pasta precisa existir: se sumiu (pendrive fora,
  /// pasta apagada), lança [FileSystemException] em vez de recriá-la.
  Future<String> saveTextInFolder({
    required String folder,
    required String fileName,
    required String content,
  });
}

/// Nome do arquivo de backup do dia [date]. O protegido ganha o sufixo
/// "-protegido" para a família saber qual precisa de senha.
String backupFileName(DateTime date, {required bool isProtected}) =>
    'alicerce-backup-${toStoredDate(date)}${isProtected ? '-protegido' : ''}'
    '.json';

final backupFilesProvider = Provider<BackupFiles>(
  (_) => const DiskBackupFiles(),
);

const backupType = XTypeGroup(
  label: 'Backup do Alicerce',
  extensions: ['json'],
);
const csvType = XTypeGroup(label: 'Planilha (CSV)', extensions: ['csv']);

final class DiskBackupFiles implements BackupFiles {
  const DiskBackupFiles();

  @override
  Future<String?> saveText({
    required String suggestedName,
    required String content,
    required XTypeGroup type,
  }) async {
    final location = await getSaveLocation(
      suggestedName: suggestedName,
      acceptedTypeGroups: [type],
    );
    if (location == null) return null;
    await File(location.path).writeAsString(content, encoding: utf8);
    return location.path;
  }

  @override
  Future<String?> pickFolder() => getDirectoryPath();

  @override
  Future<String> saveTextInFolder({
    required String folder,
    required String fileName,
    required String content,
  }) async {
    if (!await Directory(folder).exists()) {
      throw FileSystemException('A pasta não existe', folder);
    }
    final file = File('$folder${Platform.pathSeparator}$fileName');
    await file.writeAsString(content, encoding: utf8);
    return file.path;
  }

  @override
  Future<String?> pickBackupText() async {
    final file = await openFile(acceptedTypeGroups: [backupType]);
    if (file == null) return null;
    if (await file.length() > maxBackupBytes) {
      throw const BackupTooLarge(
        limitMegabytes: maxBackupBytes ~/ (1024 * 1024),
      );
    }
    try {
      return utf8.decode(await file.readAsBytes());
    } on FormatException {
      throw const UnreadableBackup();
    }
  }
}
