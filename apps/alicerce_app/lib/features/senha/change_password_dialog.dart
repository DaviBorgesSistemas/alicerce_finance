import 'package:alicerce_core/alicerce_core.dart';
import 'package:alicerce_data/alicerce_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session/session.dart';
import '../../ui/notice_banner.dart';
import '../../ui/password_field.dart';
import '../../ui/side_panel.dart';
import 'widgets/password_strength_meter.dart';

/// Abre o painel de troca de senha. Mostra uma confirmação ao terminar.
Future<void> showChangePasswordDialog(BuildContext context) async {
  final changed = await showSidePanel<bool>(
    context,
    title: 'Trocar senha',
    body: const _ChangePasswordForm(),
  );
  if (changed == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Senha trocada.')));
  }
}

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() =>
      _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  bool _isSaving = false;
  String? _currentError;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _currentError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(sessionProvider.notifier)
          .changePassword(
            currentPassword: _current.text,
            newPassword: _newPassword.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on WrongPassword {
      setState(() {
        _isSaving = false;
        _currentError = 'A senha atual não confere.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PasswordField(
            controller: _current,
            label: 'Senha atual',
            autofocus: true,
            enabled: !_isSaving,
            errorText: _currentError,
          ),
          const SizedBox(height: 18),
          PasswordField(
            controller: _newPassword,
            label: 'Nova senha',
            enabled: !_isSaving,
            validator: (text) => PasswordPolicy.problemWith(text ?? ''),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          PasswordStrengthMeter(password: _newPassword.text),
          const SizedBox(height: 18),
          PasswordField(
            controller: _confirmation,
            label: 'Repita a nova senha',
            enabled: !_isSaving,
            validator: (text) =>
                text == _newPassword.text ? null : 'As senhas não são iguais.',
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 18),
          const NoticeBanner(
            icon: LucideIcons.info,
            message:
                'O banco deste computador é recifrado com a nova senha; '
                'a senha antiga deixa de abrir o Alicerce.',
          ),
          const SizedBox(height: 22),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: _isSaving ? null : _submit,
                child: Text(_isSaving ? 'Trocando…' : 'Trocar senha'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
