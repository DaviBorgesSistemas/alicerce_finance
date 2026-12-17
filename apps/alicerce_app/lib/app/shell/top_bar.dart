import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/alertas/widgets/alerts_menu.dart';
import '../../features/backup/automatic_backup_dialog.dart';
import '../../features/backup/backup_actions.dart';
import '../../features/backup/backup_files.dart';
import '../../features/busca/key_cap.dart';
import '../../features/busca/search_palette.dart';
import '../../features/exemplo/example_actions.dart';
import '../../features/familia/family_profile_panel.dart';
import '../../features/senha/change_password_dialog.dart';
import '../session/family_name.dart';
import '../session/repositories.dart';
import '../session/session.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/screen_size.dart';

/// Barra superior: título e subtítulo da página à esquerda; busca, alertas e
/// menu da família à direita.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final screenSize = context.screenSize;
    final isMobile = screenSize.isMobile;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        screenSize.pagePadding,
        isMobile ? 12 : 22,
        screenSize.pagePadding,
        isMobile ? 10 : 16,
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.pageTitle().copyWith(
                      color: colors.ink,
                      fontSize: isMobile ? 18 : null,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // No celular o título basta: o subtítulo tiraria espaço do conteúdo.
                if (!isMobile) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTypography.small().copyWith(
                      fontSize: 13,
                      color: colors.muted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const _SearchButton(),
          const AlertsMenu(),
          const _FamilyMenu(),
        ],
      ),
    );
  }
}

/// Abre a busca global (Ctrl+K).
class _SearchButton extends StatelessWidget {
  const _SearchButton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!context.screenSize.isDesktop) {
      return IconButton(
        tooltip: 'Buscar em tudo',
        icon: const Icon(LucideIcons.search, size: 20),
        onPressed: () => showSearchPalette(context).ignore(),
      );
    }
    return Tooltip(
      message: 'Buscar em tudo (Ctrl+K)',
      child: OutlinedButton.icon(
        onPressed: () => showSearchPalette(context).ignore(),
        icon: const Icon(LucideIcons.search, size: 17),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Buscar'),
            const SizedBox(width: 18),
            const KeyCap('Ctrl K'),
          ],
        ),
        style: OutlinedButton.styleFrom(backgroundColor: colors.surface),
      ),
    );
  }
}

/// Avatar com a inicial da família e o menu com backup, exportação, "Trocar
/// senha" e "Bloquear agora".
class _FamilyMenu extends ConsumerWidget {
  const _FamilyMenu();

  /// Exportar, importar e copiar o backup: só valem para os dados da família.
  static List<Widget> _backupItems(BuildContext context, WidgetRef ref) => [
    MenuItemButton(
      leadingIcon: const Icon(LucideIcons.download, size: 18),
      onPressed: () => BackupActions(ref).exportBackup(context),
      child: const Text('Exportar backup'),
    ),
    if (ref.watch(canChooseBackupFolderProvider))
      MenuItemButton(
        leadingIcon: const Icon(LucideIcons.folderSync, size: 18),
        onPressed: () => showAutomaticBackupDialog(context),
        child: const Text('Backup automático'),
      ),
    MenuItemButton(
      leadingIcon: const Icon(LucideIcons.upload, size: 18),
      onPressed: () => BackupActions(ref).restoreBackup(context),
      child: const Text('Importar backup'),
    ),
    MenuItemButton(
      leadingIcon: const Icon(LucideIcons.fileInput, size: 18),
      onPressed: () => BackupActions(ref).restorePrototypeBackup(context),
      child: const Text('Importar backup do protótipo'),
    ),
    MenuItemButton(
      leadingIcon: const Icon(LucideIcons.fileSpreadsheet, size: 18),
      onPressed: () => BackupActions(ref).exportTransactionsCsv(context),
      child: const Text('Exportar lançamentos (CSV)'),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final familyName = ref.watch(familyNameProvider);
    final initial = familyName.isEmpty ? '?' : familyName.characters.first;
    final session = ref.watch(sessionProvider);
    final isExample = session is Unlocked && session.isExample;

    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.user, size: 18),
          onPressed: () => showFamilyProfile(context),
          child: const Text('Perfil da família'),
        ),
        const Divider(height: 1),
        if (isExample)
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.undo2, size: 18),
            onPressed: () => ExampleActions(ref).backToMyData(),
            child: const Text('Voltar aos meus dados'),
          )
        else ...[
          ..._backupItems(context, ref),
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.flaskConical, size: 18),
            onPressed: () => ExampleActions(ref).showExample(context),
            child: const Text('Ver dados de exemplo'),
          ),
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.lightbulb, size: 18),
            onPressed: () =>
                ref.read(firstUseTipsRepositoryProvider).showAllAgain(),
            child: const Text('Rever dicas de uso'),
          ),
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.keyRound, size: 18),
            onPressed: () => showChangePasswordDialog(context),
            child: const Text('Trocar senha'),
          ),
        ],
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.lock, size: 18),
          onPressed: () => ref.read(sessionProvider.notifier).lock(),
          child: const Text('Bloquear agora'),
        ),
      ],
      builder: (context, controller, _) => OutlinedButton(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.surface,
          padding: context.screenSize.isMobile
              ? const EdgeInsets.all(4)
              : const EdgeInsets.fromLTRB(4, 4, 10, 4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 9,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.lime,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                initial.toUpperCase(),
                style: AppTypography.body(
                  weight: FontWeight.w800,
                ).copyWith(fontSize: 13, color: colors.forest),
              ),
            ),
            if (!context.screenSize.isMobile) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(familyName, overflow: TextOverflow.ellipsis),
              ),
              const Icon(LucideIcons.chevronDown, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}
