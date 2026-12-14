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
}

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
