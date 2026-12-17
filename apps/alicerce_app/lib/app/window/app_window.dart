import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:window_manager/window_manager.dart';

import '../theme/app_sizes.dart';

/// Janela do Windows (no celular não faz nada): título, tamanho mínimo (1024 × 680) e posição e
/// tamanho lembrados entre uma abertura e outra.
///
/// A posição fica em `%APPDATA%\Alicerce\janela.json`, fora do banco, porque
/// a janela abre antes da senha.
abstract final class AppWindow {
  static Future<void> setUp() async {
    if (kIsWeb || !Platform.isWindows) return;
    await windowManager.ensureInitialized();
    final saved = _readSavedBounds();
    final options = WindowOptions(
      title: 'Alicerce',
      minimumSize: AppSizes.minimumWindowSize,
      size: saved?.size ?? const Size(1280, 820),
      center: saved == null,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      if (saved != null) await windowManager.setBounds(saved);
      await windowManager.show();
      await windowManager.focus();
    });
    windowManager.addListener(_BoundsSaver());
  }

  static File? get _boundsFile {
    final appData = Platform.environment['APPDATA'];
    if (appData == null) return null;
    return File('$appData\\Alicerce\\janela.json');
  }

  static Rect? _readSavedBounds() {
    try {
      final file = _boundsFile;
      if (file == null || !file.existsSync()) return null;
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final bounds = Rect.fromLTWH(
        (json['left']! as num).toDouble(),
        (json['top']! as num).toDouble(),
        (json['width']! as num).toDouble(),
        (json['height']! as num).toDouble(),
      );
      final minimum = AppSizes.minimumWindowSize;
      final isUsable =
          bounds.width >= minimum.width && bounds.height >= minimum.height;
      return isUsable ? bounds : null;
    } on Object {
      return null; // arquivo corrompido: abre no tamanho padrão
    }
  }

  static Future<void> _saveBounds() async {
    final file = _boundsFile;
    if (file == null || await windowManager.isMaximized()) return;
    final bounds = await windowManager.getBounds();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'left': bounds.left,
        'top': bounds.top,
        'width': bounds.width,
        'height': bounds.height,
      }),
    );
  }
}

/// Grava a posição meio segundo depois que a janela para de mexer.
class _BoundsSaver with WindowListener {
  Timer? _debounce;

  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), AppWindow._saveBounds);
  }

  @override
  void onWindowMoved() => _scheduleSave();

  @override
  void onWindowResized() => _scheduleSave();
}
