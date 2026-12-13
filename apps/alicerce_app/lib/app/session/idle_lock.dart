import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

/// Bloqueia o app depois de [timeout] sem mouse nem teclado
/// (docs/arquitetura/05-seguranca.md, 5.1: padrão de 15 minutos).
class IdleLock extends ConsumerStatefulWidget {
  const IdleLock({
    super.key,
    required this.child,
    this.timeout = defaultTimeout,
  });

  static const defaultTimeout = Duration(minutes: 15);

  final Widget child;
  final Duration timeout;

  @override
  ConsumerState<IdleLock> createState() => _IdleLockState();
}

class _IdleLockState extends ConsumerState<IdleLock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _restart();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _timer?.cancel();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _restart();
    return false; // só observa; a tecla segue para quem a usa
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(
      widget.timeout,
      () => ref.read(sessionProvider.notifier).lock(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restart(),
      onPointerHover: (_) => _restart(),
      onPointerSignal: (_) => _restart(),
      child: widget.child,
    );
  }
}
