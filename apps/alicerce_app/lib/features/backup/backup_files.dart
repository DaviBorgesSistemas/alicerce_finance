import 'dart:convert';
import 'dart:io';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Onde os arquivos de backup e de exportação são gravados e lidos. Os testes
/// de tela trocam por uma versão em memória.
abstract interface class BackupFiles {
  /// Entrega [content] como arquivo e devolve, em texto para o usuário, onde
  /// ele foi parar, ou `null` se cancelar. No computador pergunta onde salvar
  /// e devolve o caminho; no navegador baixa o arquivo; no celular abre a
  /// folha de compartilhar (Salvar em Arquivos, Drive, e-mail...).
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

/// Só no computador o app grava numa pasta escolhida, sem perguntar a cada
/// vez. No celular e no navegador não há acesso livre a pastas (o Android só
/// dá acesso por arquivo, e o navegador nenhum), então a cópia automática não
/// existe lá e o backup sai pela folha de compartilhar ou pelo download.
final canChooseBackupFolderProvider = Provider<bool>(
  (_) => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
);

final backupFilesProvider = Provider<BackupFiles>(
  (_) => const DiskBackupFiles(),
);

/// Android e iOS identificam o tipo por MIME ou UTI, não por extensão, e o
/// `.json` e o `.ofx` costumam chegar como "arquivo qualquer". Lá o seletor
/// não filtra; o conteúdo é conferido depois de lido.
List<XTypeGroup> acceptedTypesFor(XTypeGroup type) {
  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return isMobile ? const [] : [type];
}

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
    if (kIsWeb) return _download(suggestedName, content);
    if (defaultTargetPlatform != TargetPlatform.windows) {
      return _share(suggestedName, content);
    }
    final location = await getSaveLocation(
      suggestedName: suggestedName,
      acceptedTypeGroups: [type],
    );
    if (location == null) return null;
    await File(location.path).writeAsString(content, encoding: utf8);
    return location.path;
  }

  Future<String> _download(String fileName, String content) async {
    await _asFile(fileName, content).saveTo(fileName);
    return 'O arquivo $fileName foi baixado pelo navegador. Procure na pasta '
        'de downloads.';
  }

  Future<String?> _share(String fileName, String content) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [_asFile(fileName, content)],
        fileNameOverrides: [fileName],
      ),
    );
    if (result.status == ShareResultStatus.dismissed) return null;
    return 'O arquivo $fileName foi enviado pela folha de compartilhar.';
  }

  XFile _asFile(String fileName, String content) => XFile.fromData(
    utf8.encode(content),
    name: fileName,
    mimeType: fileName.endsWith('.csv') ? 'text/csv' : 'application/json',
  );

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
    final file = await openFile(
      acceptedTypeGroups: acceptedTypesFor(backupType),
    );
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
