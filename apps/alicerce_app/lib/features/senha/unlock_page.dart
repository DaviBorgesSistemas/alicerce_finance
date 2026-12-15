import 'dart:async';

import 'package:alicerce_data/alicerce_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session/session.dart';
import '../../ui/notice_banner.dart';
import '../../ui/password_field.dart';
import 'widgets/auth_layout.dart';

/// Pede a senha para abrir o banco. Depois de 5 erros seguidos, impõe uma
/// espera crescente e mostra a contagem.
class UnlockPage extends ConsumerStatefulWidget {
  const UnlockPage({super.key});

  @override
  ConsumerState<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends ConsumerState<UnlockPage> {
  final _password = TextEditingController();
  bool _isOpening = false;
  String? _error;
  Duration _wait = Duration.zero;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _refreshWait();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _password.dispose();
    super.dispose();
  }

  /// Atualiza a espera a cada segundo enquanto ela durar.
  void _refreshWait() {
    _countdown?.cancel();
    _wait = ref.read(sessionProvider.notifier).remainingWait;
    if (_wait == Duration.zero) return;
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = ref.read(sessionProvider.notifier).remainingWait;
      setState(() => _wait = remaining);
      if (remaining == Duration.zero) timer.cancel();
    });
  }

  Future<void> _submit() async {
    if (_password.text.isEmpty || _wait > Duration.zero || _isOpening) return;
    setState(() {
      _isOpening = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).unlock(_password.text);
    } on WrongPassword {
      _showError('A senha não confere. Verifique o Caps Lock e tente de novo.');
    } on OpenDatabaseFailure catch (failure) {
      _showError(failure.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _isOpening = false;
      _error = message;
      _password.clear();
    });
    _refreshWait();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final isWaiting = _wait > Duration.zero;
    return AuthLayout(
      title: 'Bem-vindos de volta',
      description: 'Digite a senha da família para abrir o Alicerce.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PasswordField(
            controller: _password,
            label: 'Senha',
            autofocus: true,
            enabled: !_isOpening && !isWaiting,
            onSubmitted: (_) => _submit(),
          ),
          if (error != null || isWaiting) ...[
            const SizedBox(height: 14),
            NoticeBanner(
              icon: isWaiting ? LucideIcons.clock : LucideIcons.circleAlert,
              isError: !isWaiting,
              message: isWaiting
                  ? 'Muitas tentativas erradas. Tente de novo em '
                        '${_formatWait(_wait)}.'
                  : error!,
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _isOpening || isWaiting ? null : _submit,
            child: Text(_isOpening ? 'Abrindo…' : 'Abrir'),
          ),
        ],
      ),
    );
  }

  /// `0:30`, `2:00`.
  static String _formatWait(Duration wait) {
    final seconds = (wait.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}
