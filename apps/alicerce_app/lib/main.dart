import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/alicerce_app.dart';
import 'app/window/app_window.dart';
import 'features/alertas/system_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
  await AppWindow.setUp();
  final systemNotifier = await WindowsSystemNotifier.setUp();
  runApp(
    ProviderScope(
      overrides: [
        if (systemNotifier != null)
          systemNotifierProvider.overrideWithValue(systemNotifier),
      ],
      child: const AlicerceApp(),
    ),
  );
}
