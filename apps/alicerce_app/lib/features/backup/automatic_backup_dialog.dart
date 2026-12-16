import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session/repositories.dart';
import '../../app/theme/app_colors.dart';
import '../../ui/format/formatters.dart';
import 'backup_files.dart';
import 'backup_providers.dart';

/// Escolhe a pasta da cópia automática do backup e mostra quando foi o
/// último backup.
Future<void> showAutomaticBackupDialog(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (context) => const _AutomaticBackupDialog(),
    );

class _AutomaticBackupDialog extends ConsumerWidget {
  const _AutomaticBackupDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(backupSettingsProvider).value ?? const BackupSettings();
    final folder = settings.automaticCopyFolder;

    return AlertDialog(
      title: const Text('Backup automático'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Text(
              'Ao abrir o Alicerce, uma cópia do backup é salva na pasta '
              'escolhida a cada ${automaticCopyInterval.inDays} dias. Ela '
              'é protegida pela senha do app, então pode ficar numa pasta '
              'de nuvem, como o OneDrive.',
            ),
            _FolderLine(folder: folder),
            Text(
              _lastBackupText(settings.lastBackupAt),
              style: TextStyle(color: context.colors.muted),
            ),
          ],
        ),
      ),
      actions: [
        if (folder != null)
          TextButton(
            onPressed: () => ref
                .read(backupSettingsRepositoryProvider)
                .saveAutomaticCopyFolder(null),
            child: const Text('Desligar'),
          ),
        OutlinedButton(
          onPressed: () => _chooseFolder(ref),
          child: Text(folder == null ? 'Escolher pasta' : 'Trocar pasta'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }

  Future<void> _chooseFolder(WidgetRef ref) async {
    final folder = await ref.read(backupFilesProvider).pickFolder();
    if (folder == null) return;
    await ref
        .read(backupSettingsRepositoryProvider)
        .saveAutomaticCopyFolder(folder);
  }

  static String _lastBackupText(DateTime? lastBackupAt) => lastBackupAt == null
      ? 'Ainda não foi feito nenhum backup.'
      : 'Último backup: ${Formatters.date(lastBackupAt.toLocal())}.';
}

class _FolderLine extends StatelessWidget {
  const _FolderLine({required this.folder});

  final String? folder;

  @override
  Widget build(BuildContext context) {
    final folder = this.folder;
    if (folder == null) {
      return const Text('Desligado: nenhuma pasta escolhida.');
    }
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Pasta: '),
          TextSpan(
            text: folder,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
