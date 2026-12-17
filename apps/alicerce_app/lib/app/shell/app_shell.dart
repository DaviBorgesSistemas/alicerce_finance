import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ajuda/destination_tip.dart';
import '../../features/alertas/notifications_host.dart';
import '../../features/backup/automatic_backup.dart';
import '../../features/backup/backup_providers.dart';
import '../navigation/destinations.dart';
import '../session/idle_lock.dart';
import '../session/family_name.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/screen_size.dart';
import 'app_tab_bar.dart';
import 'app_shortcuts.dart';
import 'example_banner.dart';
import 'sidebar.dart';
import 'top_bar.dart';

/// Moldura das telas do app: menu lateral (ou barra inferior e gaveta, no
/// celular), barra superior e o conteúdo da página atual. Bloqueia sozinho depois de um tempo sem uso.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destination = Destination.fromPath(location);
    final familyName = ref.watch(familyNameProvider);
    ref.listen(automaticBackupProvider, (_, result) {
      final failure = result.value;
      if (failure is! AutomaticBackupFailed) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    });

    return IdleLock(
      child: NotificationsHost(
        child: AppShortcuts(
          child: _ShellLayout(
            destination: destination,
            title: _pageTitle(destination, familyName),
            child: child,
          ),
        ),
      ),
    );
  }

  /// Na Início o título é uma saudação, como no protótipo.
  static String _pageTitle(Destination? destination, String familyName) {
    if (destination != Destination.inicio || familyName.isEmpty) {
      return destination?.title ?? '';
    }
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Bom dia'
        : hour < 18
        ? 'Boa tarde'
        : 'Boa noite';
    return '$greeting, $familyName!';
  }
}

/// Monta o menu conforme a largura da janela: lateral completo (desktop),
/// trilho de ícones (tablet) ou barra inferior com gaveta (celular).
class _ShellLayout extends StatelessWidget {
  const _ShellLayout({
    required this.destination,
    required this.title,
    required this.child,
  });

  final Destination? destination;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screenSize = context.screenSize;
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopBar(title: title, subtitle: destination?.subtitle ?? ''),
        const ExampleBanner(),
        DestinationTip(destination: destination),
        Expanded(child: child),
      ],
    );

    if (screenSize.isMobile) {
      return Scaffold(
        drawer: _MenuDrawer(current: destination),
        bottomNavigationBar: AppTabBar(current: destination),
        body: SafeArea(bottom: false, child: page),
      );
    }
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Sidebar(
            current: destination,
            style: screenSize.isDesktop ? SidebarStyle.full : SidebarStyle.rail,
          ),
          Expanded(child: page),
        ],
      ),
    );
  }
}

/// Gaveta do celular, com o menu completo.
class _MenuDrawer extends StatelessWidget {
  const _MenuDrawer({required this.current});

  final Destination? current;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Drawer(
      width: math.min(AppSizes.drawerWidth, width * 0.84),
      backgroundColor: context.colors.forest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Sidebar(
          current: current,
          style: SidebarStyle.drawer,
          onNavigated: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
