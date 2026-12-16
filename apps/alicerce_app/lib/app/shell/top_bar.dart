import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/backup/backup_actions.dart';
import '../../features/busca/key_cap.dart';
import '../../features/busca/search_palette.dart';
import '../../features/familia/family_profile_panel.dart';
import '../../features/senha/change_password_dialog.dart';
import '../session/family_name.dart';
import '../session/session.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_typography.dart';

/// Barra superior: título e subtítulo da página à esquerda; busca, alertas e
/// menu da família à direita.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        22,
        AppSizes.pagePadding,
        16,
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
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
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
            ),
          ),
          const _SearchButton(),
          const _AlertsButton(),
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

class _AlertsButton extends StatelessWidget {
  const _AlertsButton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      tooltip: 'Sem alertas',
      onPressed: () {},
      icon: const Icon(LucideIcons.bell, size: 19),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(AppSizes.minimumTapTarget),
        backgroundColor: colors.surface,
        foregroundColor: colors.ink2,
        side: BorderSide(color: colors.line2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
      ),
    );
  }
}

/// Avatar com a inicial da família e o menu com backup, exportação, "Trocar
/// senha" e "Bloquear agora".
class _FamilyMenu extends ConsumerWidget {
  const _FamilyMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final familyName = ref.watch(familyNameProvider);
    final initial = familyName.isEmpty ? '?' : familyName.characters.first;

    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.user, size: 18),
          onPressed: () => showFamilyProfile(context),
          child: const Text('Perfil da família'),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.download, size: 18),
          onPressed: () => BackupActions(ref).exportBackup(context),
          child: const Text('Exportar backup'),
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
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.keyRound, size: 18),
          onPressed: () => showChangePasswordDialog(context),
          child: const Text('Trocar senha'),
        ),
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
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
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
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(familyName, overflow: TextOverflow.ellipsis),
            ),
            const Icon(LucideIcons.chevronDown, size: 16),
          ],
        ),
      ),
    );
  }
}
