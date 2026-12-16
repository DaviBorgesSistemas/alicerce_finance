import 'dart:async';

import 'package:alicerce_app/features/alertas/system_notifier.dart';
import 'package:alicerce_core/alicerce_core.dart';

/// [NotificationSettingsRepository] em memória.
final class FakeNotificationSettingsRepository
    implements NotificationSettingsRepository {
  FakeNotificationSettingsRepository({bool isSystemEnabled = true})
    : _settings = NotificationSettings(isSystemEnabled: isSystemEnabled);

  NotificationSettings _settings;
  final _changes = StreamController<NotificationSettings>.broadcast();

  @override
  Stream<NotificationSettings> watch() async* {
    yield _settings;
    yield* _changes.stream;
  }

  @override
  Future<NotificationSettings> read() async => _settings;

  @override
  Future<void> saveSystemEnabled({required bool isEnabled}) async {
    _settings = NotificationSettings(
      isSystemEnabled: isEnabled,
      notifiedKeys: _settings.notifiedKeys,
    );
    _changes.add(_settings);
  }

  @override
  Future<void> markNotified(Iterable<String> keys, DateTime at) async {
    _settings = NotificationSettings(
      isSystemEnabled: _settings.isSystemEnabled,
      notifiedKeys: {
        ..._settings.notifiedKeys,
        for (final key in keys) key: at,
      },
    );
    _changes.add(_settings);
  }
}

/// Guarda os avisos que o app pediu ao sistema, em vez de mostrá-los.
final class RecordingSystemNotifier implements SystemNotifier {
  RecordingSystemNotifier({this.isUnavailable = false});

  /// Simula um Windows que recusa o aviso.
  final bool isUnavailable;
  final shown = <SystemNotice>[];

  @override
  Future<void> show(SystemNotice notice) async {
    if (isUnavailable) throw const SystemNotifierUnavailable();
    shown.add(notice);
  }
}
