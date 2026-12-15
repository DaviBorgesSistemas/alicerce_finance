import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/session/session.dart';
import 'backup_dialogs.dart';
import 'backup_files.dart';

/// O que se faz com backup e exportação, pelo menu da família: exportar o
/// backup, restaurar um backup (do Alicerce ou do protótipo) e exportar os
/// lançamentos em CSV.
///
/// Lê as dependências na criação, para continuar funcionando depois que o
/// menu que pediu a ação fechou.
final class BackupActions {
  BackupActions(WidgetRef ref)
    : _repository = ref.read(backupRepositoryProvider),
      _files = ref.read(backupFilesProvider),
      _session = ref.read(sessionProvider.notifier),
      _today = ref.read(clockProvider)();

  final BackupRepository _repository;
  final BackupFiles _files;
  final SessionController _session;
  final DateTime _today;

  static const _unencryptedWarning =
      'O backup tem todos os dados financeiros da família e não é '
      'criptografado. Guarde em um lugar seguro, como um pendrive seu.';

  /// Pergunta onde salvar e grava o backup de todos os dados.
  Future<void> exportBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final String? path;
    try {
      final backup = await _repository.export();
      path = await _files.saveText(
        suggestedName: 'alicerce-backup-${toStoredDate(_today)}.json',
        content: backup.toJson(),
        type: backupType,
      );
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível salvar o backup. Tente de novo.',
      );
      return;
    }
    if (path == null || !context.mounted) return;
    await showFileSavedDialog(
      context,
      title: 'Backup salvo',
      path: path,
      warning: _unencryptedWarning,
    );
  }

  /// Pergunta onde salvar e grava os lançamentos em CSV.
  Future<void> exportTransactionsCsv(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final String? path;
    try {
      path = await _files.saveText(
        suggestedName: 'alicerce-lancamentos-${toStoredDate(_today)}.csv',
        content: await _repository.exportTransactionsCsv(),
        type: csvType,
      );
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível salvar o arquivo. Tente de novo.',
      );
      return;
    }
    if (path == null || !context.mounted) return;
    await showFileSavedDialog(
      context,
      title: 'Lançamentos exportados',
      path: path,
    );
  }

  /// Escolhe o arquivo, mostra o que há nele e, confirmado, substitui os
  /// dados deste computador pelos do backup.
  Future<void> restoreBackup(BuildContext context) => _readAndRestore(
    context,
    convert: (text) => (
      BackupDocument.parse(text, currentSchemaVersion: currentSchemaVersion),
      null,
    ),
  );

  /// Igual a [restoreBackup], para o arquivo "Exportar backup" do protótipo:
  /// converte reais em centavos e avisa o que não vem junto.
  Future<void> restorePrototypeBackup(BuildContext context) => _readAndRestore(
    context,
    convert: (text) {
      final conversion = PrototypeBackup.convert(
        text,
        schemaVersion: currentSchemaVersion,
        now: _today,
      );
      return (
        conversion.document,
        PrototypeImportNotes(
          notCarriedOver: conversion.notCarriedOver,
          skippedTransactionCount: conversion.skippedTransactionCount,
        ),
      );
    },
  );

  Future<void> _readAndRestore(
    BuildContext context, {
    required (BackupDocument, PrototypeImportNotes?) Function(String text)
    convert,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final BackupDocument backup;
    final PrototypeImportNotes? notes;
    try {
      final text = await _files.pickBackupText();
      if (text == null) return;
      (backup, notes) = convert(text);
    } on BackupFailure catch (failure) {
      _showMessage(messenger, failure.message);
      return;
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível abrir o arquivo. Tente de novo.',
      );
      return;
    }
    if (!context.mounted) return;
    if (!await confirmRestoreDialog(
      context,
      backup.preview,
      prototypeNotes: notes,
    )) {
      return;
    }

    try {
      await _repository.restore(backup);
      // A família do backup pode ser outra: as telas passam a usar a nova.
      await _session.reloadHousehold();
    } on BackupFailure catch (failure) {
      _showMessage(messenger, failure.message);
      return;
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível restaurar o backup. Seus dados atuais continuam '
        'como estavam.',
      );
      return;
    }
    _showMessage(messenger, 'Backup restaurado.');
  }

  void _showMessage(ScaffoldMessengerState messenger, String message) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
}
