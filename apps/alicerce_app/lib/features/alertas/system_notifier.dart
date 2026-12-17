import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:window_manager/window_manager.dart';

/// Um aviso para o Centro de Notificações do sistema.
final class SystemNotice {
  const SystemNotice({
    required this.title,
    required this.body,
    required this.onClick,
  });

  final String title;
  final String body;

  /// O que fazer quando a pessoa clica no aviso (com o app já em primeiro
  /// plano).
  final VoidCallback onClick;
}

/// O sistema não deixou mostrar o aviso (recurso indisponível neste
/// computador). O alerta continua no sino do app.
final class SystemNotifierUnavailable implements Exception {
  const SystemNotifierUnavailable();
}

/// Quem mostra avisos fora da janela do app. Separado do resto para os
/// testes usarem um de mentira.
abstract interface class SystemNotifier {
  /// Mostra [notice]; lança [SystemNotifierUnavailable] se o sistema não
  /// deixar.
  Future<void> show(SystemNotice notice);
}

/// Não mostra nada: padrão dos testes e de plataformas sem aviso do sistema.
final class NoSystemNotifier implements SystemNotifier {
  const NoSystemNotifier();

  @override
  Future<void> show(SystemNotice notice) async {}
}

/// Avisos do Centro de Notificações do Windows (toast).
final class WindowsSystemNotifier implements SystemNotifier {
  const WindowsSystemNotifier._();

  static const _appName = 'Alicerce';

  /// Prepara o Windows para receber os avisos do app. Devolve `null` fora do
  /// Windows.
  static Future<WindowsSystemNotifier?> setUp() async {
    if (kIsWeb || !Platform.isWindows) return null;
    await localNotifier.setup(
      appName: _appName,
      shortcutPolicy: ShortcutPolicy.requireCreate,
    );
    return const WindowsSystemNotifier._();
  }

  @override
  Future<void> show(SystemNotice notice) async {
    final notification = LocalNotification(
      title: notice.title,
      body: notice.body,
    );
    notification.onClick = () {
      _bringWindowToFront().ignore();
      notice.onClick();
    };
    notification.onClose = (_) => notification.destroy().ignore();
    try {
      await notification.show();
    } on PlatformException {
      throw const SystemNotifierUnavailable();
    } on MissingPluginException {
      throw const SystemNotifierUnavailable();
    }
  }

  static Future<void> _bringWindowToFront() async {
    if (await windowManager.isMinimized()) await windowManager.restore();
    await windowManager.show();
    await windowManager.focus();
  }
}

/// Quem mostra os avisos do sistema; o `main` troca pelo do Windows.
final systemNotifierProvider = Provider<SystemNotifier>(
  (_) => const NoSystemNotifier(),
);
