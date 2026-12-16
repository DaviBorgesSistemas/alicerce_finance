import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../app/session/session.dart';
import 'automatic_backup.dart';
import 'backup_files.dart';

/// As preferências de backup deste computador, ao vivo.
final backupSettingsProvider = StreamProvider<BackupSettings>(
  (ref) => ref.watch(backupSettingsRepositoryProvider).watch(),
);

/// A Início deve lembrar o backup? Falso enquanto o app está bloqueado.
final backupReminderDueProvider = StreamProvider<bool>((ref) {
  final session = ref.watch(sessionProvider);
  if (session is! Unlocked) return Stream.value(false);
  final now = ref.watch(clockProvider);
  final householdCreatedAt = DateTime.parse(session.household.createdAt);
  return ref
      .watch(backupSettingsRepositoryProvider)
      .watch()
      .map(
        (settings) => isBackupReminderDue(
          settings: settings,
          householdCreatedAt: householdCreatedAt,
          now: now(),
        ),
      );
});

/// Roda a cópia automática uma vez ao abrir o app (e de novo se o app for
/// bloqueado e aberto). A moldura do app observa o resultado para avisar de
/// falhas.
final automaticBackupProvider = FutureProvider<AutomaticBackupResult>((ref) {
  final session = ref.watch(sessionProvider);
  if (session is! Unlocked) return const AutomaticBackupNotDue();
  return AutomaticBackup(
    backups: ref.watch(backupRepositoryProvider),
    settings: ref.watch(backupSettingsRepositoryProvider),
    protection: ref.watch(backupProtectionProvider),
    files: ref.watch(backupFilesProvider),
    password: ref.read(sessionProvider.notifier).openPassword,
    now: ref.watch(clockProvider),
  ).runIfDue();
});
