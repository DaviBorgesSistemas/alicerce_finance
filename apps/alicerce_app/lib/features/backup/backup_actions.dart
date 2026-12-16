import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/session/session.dart';
import 'backup_dialogs.dart';
import 'backup_files.dart';
import 'backup_password_dialogs.dart';

/// O que se faz com backup e exportação, pelo menu da família: exportar o
/// backup, restaurar um backup (do Alicerce ou do protótipo) e exportar os
/// lançamentos em CSV.
///
/// Lê as dependências na criação, para continuar funcionando depois que o
/// menu que pediu a ação fechou.
final class BackupActions {
  BackupActions(WidgetRef ref)
    : _repository = ref.read(backupRepositoryProvider),
      _settings = ref.read(backupSettingsRepositoryProvider),
      _protection = ref.read(backupProtectionProvider),
      _files = ref.read(backupFilesProvider),
      _session = ref.read(sessionProvider.notifier),
      _today = ref.read(clockProvider)();

  final BackupRepository _repository;
  final BackupSettingsRepository _settings;
  final BackupProtection _protection;
  final BackupFiles _files;
  final SessionController _session;
  final DateTime _today;

  static const _protectedWarning =
      'O backup está protegido pela senha que você escolheu. Sem ela, não '
      'há como abri-lo: guarde-a em um lugar seguro.';

  static const _unencryptedWarning =
      'O backup tem todos os dados financeiros da família e não é '
      'criptografado. Guarde em um lugar seguro, como um pendrive seu.';

  /// Pergunta se o backup leva senha e onde salvar, e grava o backup de todos
  /// os dados. Anota a data para o lembrete da Início.
  Future<void> exportBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showBackupProtectionDialog(context);
    if (choice == null) return;

    final String? path;
    try {
      final backupJson = (await _repository.export()).toJson();
      final password = choice.password;
      path = await _files.saveText(
        suggestedName: backupFileName(_today, isProtected: choice.isProtected),
        content: password == null
            ? backupJson
            : await _protection.protect(backupJson, password: password),
        type: backupType,
      );
    } on Object {
      _showMessage(
        messenger,
        'Não foi possível salvar o backup. Tente de novo.',
      );
      return;
    }
    if (path == null) return;
    await _settings.recordBackup(_today, isAutomaticCopy: false);
    if (!context.mounted) return;
    await showFileSavedDialog(
      context,
      title: 'Backup salvo',
      path: path,
      warning: choice.isProtected ? _protectedWarning : _unencryptedWarning,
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
    canBeProtected: true,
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
    bool canBeProtected = false,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final BackupDocument backup;
    final PrototypeImportNotes? notes;
    try {
      var text = await _files.pickBackupText();
      if (text == null) return;
      if (canBeProtected && BackupProtection.isProtected(text)) {
        if (!context.mounted) return;
        text = await _openProtectedBackup(context, text);
        if (text == null) return;
      }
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

  /// Pede a senha do backup e devolve o texto aberto; `null` se cancelar.
  Future<String?> _openProtectedBackup(
    BuildContext context,
    String protectedText,
  ) => showBackupPasswordDialog(
    context,
    openWithPassword: (password) =>
        _protection.unprotect(protectedText, password: password),
  );

  void _showMessage(ScaffoldMessengerState messenger, String message) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
}
