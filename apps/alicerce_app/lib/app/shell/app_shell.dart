import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ajuda/destination_tip.dart';
import '../../features/alertas/notifications_host.dart';
import '../../features/backup/automatic_backup.dart';
import '../../features/backup/backup_providers.dart';
import '../navigation/destinations.dart';
import '../session/idle_lock.dart';
import '../session/family_name.dart';
import '../theme/app_sizes.dart';
import 'app_shortcuts.dart';
import 'example_banner.dart';
import 'sidebar.dart';
import 'top_bar.dart';

/// Moldura das telas do app: menu lateral, barra superior e o conteúdo da
/// página atual. Bloqueia sozinho depois de um tempo sem uso.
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
          child: Scaffold(
            body: LayoutBuilder(
              builder: (context, constraints) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Sidebar(
                    current: destination,
                    isCompact:
                        constraints.maxWidth < AppSizes.compactBreakpoint,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TopBar(
                          title: _pageTitle(destination, familyName),
                          subtitle: destination?.subtitle ?? '',
                        ),
                        const ExampleBanner(),
                        DestinationTip(destination: destination),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
