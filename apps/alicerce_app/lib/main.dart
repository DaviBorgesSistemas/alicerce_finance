import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/alicerce_app.dart';
import 'app/session/database_location_resolver.dart';
import 'app/session/session.dart';
import 'app/window/app_window.dart';
import 'features/alertas/system_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
  await AppWindow.setUp();
  final databaseLocation = await resolveDatabaseLocation();
  final databaseExists = await databaseLocation.exists();
  final systemNotifier = await WindowsSystemNotifier.setUp();
  runApp(
    ProviderScope(
      overrides: [
        databaseLocationProvider.overrideWithValue(databaseLocation),
        databaseExistedAtStartupProvider.overrideWithValue(databaseExists),
        if (systemNotifier != null)
          systemNotifierProvider.overrideWithValue(systemNotifier),
      ],
      child: const AlicerceApp(),
    ),
  );
}
