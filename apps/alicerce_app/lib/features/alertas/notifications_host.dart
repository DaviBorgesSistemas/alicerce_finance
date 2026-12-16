import 'dart:async';

import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../agenda/agenda_providers.dart';
import '../inicio/inicio_providers.dart';
import 'alert_actions.dart';
import 'alert_providers.dart';
import 'system_notification_dispatcher.dart';
import 'system_notifier.dart';

/// Fica por trás do app aberto: manda os alertas novos para o Windows e, de
/// tempos em tempos, refaz a conta do dia (o app pode ficar aberto por dias).
class NotificationsHost extends ConsumerStatefulWidget {
  const NotificationsHost({super.key, required this.child});

  final Widget child;

  /// De quanto em quanto tempo o app confere se o dia virou.
  static const refreshInterval = Duration(minutes: 30);

  @override
  ConsumerState<NotificationsHost> createState() => _NotificationsHostState();
}

class _NotificationsHostState extends ConsumerState<NotificationsHost> {
  late final SystemNotificationDispatcher _dispatcher;
  Timer? _refreshTimer;
  bool _isDispatching = false;
  List<AppAlert>? _latestAlerts;

  @override
  void initState() {
    super.initState();
    _dispatcher = SystemNotificationDispatcher(
      settings: ref.read(notificationSettingsRepositoryProvider),
      notifier: ref.read(systemNotifierProvider),
      now: ref.read(clockProvider),
      onOpenAlert: _openAlert,
    );
    _refreshTimer = Timer.periodic(
      NotificationsHost.refreshInterval,
      (_) => _refreshToday(),
    );
    ref.listenManual(appAlertsProvider, (_, alerts) {
      final value = alerts.value;
      if (value != null) _dispatchLatest(value).ignore();
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  /// Vira o dia: refaz "hoje" e o mês atual, e os alertas se recalculam.
  void _refreshToday() {
    ref
      ..invalidate(todayProvider)
      ..invalidate(homeMonthProvider);
  }

  /// Um aviso de cada vez: se os alertas mudam enquanto o anterior ainda é
  /// gravado, só a lista mais recente é enviada depois.
  Future<void> _dispatchLatest(List<AppAlert> alerts) async {
    _latestAlerts = alerts;
    if (_isDispatching) return;
    _isDispatching = true;
    try {
      for (
        var pending = _takeLatest();
        pending != null;
        pending = _takeLatest()
      ) {
        await _dispatcher.dispatch(pending);
      }
    } finally {
      _isDispatching = false;
    }
  }

  List<AppAlert>? _takeLatest() {
    final latest = _latestAlerts;
    _latestAlerts = null;
    return latest;
  }

  void _openAlert(AppAlert alert) {
    if (!mounted) return;
    AlertActions(context, ref).open(alert);
  }
}
