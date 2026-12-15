import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session/session.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../ui/notice_banner.dart';
import '../../ui/password_field.dart';
import 'widgets/auth_layout.dart';
import 'widgets/password_strength_meter.dart';

/// Primeira execução: cria a senha que protege o banco.
class CreatePasswordPage extends ConsumerStatefulWidget {
  const CreatePasswordPage({super.key});

  @override
  ConsumerState<CreatePasswordPage> createState() => _CreatePasswordPageState();
}

class _CreatePasswordPageState extends ConsumerState<CreatePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _understandsNoRecovery = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_understandsNoRecovery) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).createPassword(_password.text);
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error =
            'Não foi possível criar o banco. Verifique se há espaço em '
            'disco e tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final error = _error;
    return AuthLayout(
      title: 'Crie a senha da família',
      description:
          'Ela protege todos os dados deste computador. O Alicerce '
          'pede a senha sempre que abrir.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PasswordField(
              controller: _password,
              label: 'Senha',
              autofocus: true,
              enabled: !_isSaving,
              validator: (text) => PasswordPolicy.problemWith(text ?? ''),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            PasswordStrengthMeter(password: _password.text),
            const SizedBox(height: 18),
            PasswordField(
              controller: _confirmation,
              label: 'Repita a senha',
              enabled: !_isSaving,
              validator: (text) =>
                  text == _password.text ? null : 'As senhas não são iguais.',
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            const NoticeBanner(
              icon: LucideIcons.triangleAlert,
              message:
                  'Não existe "esqueci a senha". Sem ela, os dados só '
                  'voltam por um backup. Guarde-a num lugar seguro.',
            ),
            const SizedBox(height: 8),
            // O cartão do layout tem cor de fundo e esconderia o toque do
            // item; o Material próprio devolve o efeito e o foco visível.
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                value: _understandsNoRecovery,
                onChanged: _isSaving
                    ? null
                    : (value) => setState(
                        () => _understandsNoRecovery = value ?? false,
                      ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: colors.forest2,
                title: Text(
                  'Entendi que a senha não pode ser recuperada.',
                  style: AppTypography.body(weight: FontWeight.w600),
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              NoticeBanner(
                icon: LucideIcons.circleAlert,
                message: error,
                isError: true,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _understandsNoRecovery && !_isSaving ? _submit : null,
              child: Text(_isSaving ? 'Criando…' : 'Criar senha'),
            ),
          ],
        ),
      ),
    );
  }
}
