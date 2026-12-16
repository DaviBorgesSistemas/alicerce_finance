import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../ui/callout.dart';
import '../backup_actions.dart';
import '../backup_providers.dart';

/// Aviso na Início de que já faz tempo desde o último backup, com o botão
/// para fazê-lo agora. Some sozinho assim que um backup é salvo.
class BackupReminderCard extends ConsumerWidget {
  const BackupReminderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDue = ref.watch(backupReminderDueProvider).value ?? false;
    if (!isDue) return const SizedBox.shrink();

    return Callout(
      icon: LucideIcons.archive,
      accent: context.colors.warning,
      message: const TextSpan(
        children: [
          TextSpan(
            text: 'Faz tempo que vocês não fazem backup. ',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text:
                'Se o computador falhar, é o backup que traz os dados de '
                'volta. Guardem uma cópia em um lugar seguro.',
          ),
        ],
      ),
      trailing: FilledButton(
        onPressed: () => BackupActions(ref).exportBackup(context),
        child: const Text('Fazer backup agora'),
      ),
    );
  }
}
