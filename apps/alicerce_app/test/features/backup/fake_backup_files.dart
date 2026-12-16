import 'dart:async';
import 'dart:io';

import 'package:alicerce_app/features/backup/backup_files.dart';
import 'package:alicerce_core/alicerce_core.dart';
import 'package:file_selector/file_selector.dart';

/// Os arquivos de backup em memória: nada vai para o disco.
final class FakeBackupFiles implements BackupFiles {
  /// O texto que o "seletor" devolve ao pedir um backup; `null` = cancelou.
  String? pickedText;

  /// A pasta que o "seletor" devolve; `null` = cancelou.
  String? pickedFolder;

  /// Pastas que "não existem": gravar nelas falha.
  final missingFolders = <String>{};

  /// Nome sugerido → conteúdo, dos arquivos salvos pelo diálogo "Salvar como".
  final saved = <String, String>{};

  /// Pasta → (nome → conteúdo), dos arquivos gravados sem perguntar.
  final savedInFolders = <String, Map<String, String>>{};

  @override
  Future<String?> saveText({
    required String suggestedName,
    required String content,
    required XTypeGroup type,
  }) async {
    saved[suggestedName] = content;
    return r'C:\Backups\' + suggestedName;
  }

  @override
  Future<String?> pickBackupText() async => pickedText;

  @override
  Future<String?> pickFolder() async => pickedFolder;

  @override
  Future<String> saveTextInFolder({
    required String folder,
    required String fileName,
    required String content,
  }) async {
    if (missingFolders.contains(folder)) {
      throw FileSystemException('A pasta não existe', folder);
    }
    (savedInFolders[folder] ??= {})[fileName] = content;
    return '$folder\\$fileName';
  }
}

/// As preferências de backup em memória, com o mesmo comportamento do banco.
final class FakeBackupSettingsRepository implements BackupSettingsRepository {
  FakeBackupSettingsRepository([
    BackupSettings initial = const BackupSettings(),
  ]) : _current = initial;

  BackupSettings _current;
  final _changes = StreamController<BackupSettings>.broadcast();

  @override
  Stream<BackupSettings> watch() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  Future<BackupSettings> read() async => _current;

  @override
  Future<void> saveAutomaticCopyFolder(String? folder) async {
    _set(
      BackupSettings(
        automaticCopyFolder: folder,
        lastBackupAt: _current.lastBackupAt,
        lastAutomaticCopyAt: _current.lastAutomaticCopyAt,
      ),
    );
  }

  @override
  Future<void> recordBackup(
    DateTime at, {
    required bool isAutomaticCopy,
  }) async {
    _set(
      BackupSettings(
        automaticCopyFolder: _current.automaticCopyFolder,
        lastBackupAt: at,
        lastAutomaticCopyAt: isAutomaticCopy
            ? at
            : _current.lastAutomaticCopyAt,
      ),
    );
  }

  void _set(BackupSettings next) {
    _current = next;
    _changes.add(next);
  }
}
