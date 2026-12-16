import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/notice_banner.dart';
import '../../ui/password_field.dart';
import '../senha/widgets/password_strength_meter.dart';

/// Como o backup será gravado: com a senha escolhida, ou sem proteção.
final class BackupProtectionChoice {
  const BackupProtectionChoice.unprotected() : password = null;
  const BackupProtectionChoice.withPassword(String this.password);

  /// A senha do arquivo; `null` = arquivo sem proteção.
  final String? password;

  bool get isProtected => password != null;
}

/// Pergunta se o backup deve ser protegido por senha. Devolve `null` se o
/// usuário cancelar (nada é salvo).
Future<BackupProtectionChoice?> showBackupProtectionDialog(
  BuildContext context,
) => showDialog<BackupProtectionChoice>(
  context: context,
  builder: (context) => const _BackupProtectionDialog(),
);

/// Pede a senha de um backup protegido e abre o arquivo com ela. Devolve o
/// texto do backup, ou `null` se o usuário cancelar.
///
/// [openWithPassword] faz a abertura (que leva um ou dois segundos) e lança
/// [WrongBackupPassword] se a senha não servir; o erro aparece no próprio
/// campo e a pessoa pode tentar de novo.
Future<String?> showBackupPasswordDialog(
  BuildContext context, {
  required Future<String> Function(String password) openWithPassword,
}) => showDialog<String>(
  context: context,
  barrierDismissible: false,
  builder: (context) => _BackupPasswordDialog(openWithPassword),
);

class _BackupProtectionDialog extends StatefulWidget {
  const _BackupProtectionDialog();

  @override
  State<_BackupProtectionDialog> createState() =>
      _BackupProtectionDialogState();
}

class _BackupProtectionDialogState extends State<_BackupProtectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _saveProtected() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop(BackupProtectionChoice.withPassword(_password.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Proteger o backup com senha?'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                const Text(
                  'O backup tem todos os dados financeiros da família. Com '
                  'senha, só quem a souber consegue abrir o arquivo.',
                ),
                PasswordField(
                  controller: _password,
                  label: 'Senha do backup',
                  autofocus: true,
                  validator: (text) => PasswordPolicy.problemWith(text ?? ''),
                  onChanged: (_) => setState(() {}),
                ),
                PasswordStrengthMeter(password: _password.text),
                PasswordField(
                  controller: _confirmation,
                  label: 'Repita a senha',
                  validator: (text) => text == _password.text
                      ? null
                      : 'As senhas não são iguais.',
                  onSubmitted: (_) => _saveProtected(),
                ),
                const NoticeBanner(
                  icon: LucideIcons.triangleAlert,
                  message:
                      'Esta senha não é guardada em lugar nenhum. Se esquecê-la, '
                      'este backup não abre mais.',
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(const BackupProtectionChoice.unprotected()),
          child: const Text('Salvar sem senha'),
        ),
        FilledButton(
          onPressed: _saveProtected,
          child: const Text('Proteger e salvar'),
        ),
      ],
    );
  }
}

class _BackupPasswordDialog extends StatefulWidget {
  const _BackupPasswordDialog(this.openWithPassword);

  final Future<String> Function(String password) openWithPassword;

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _password = TextEditingController();
  bool _isOpening = false;
  String? _errorText;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_password.text.isEmpty) {
      setState(() => _errorText = 'Digite a senha do backup.');
      return;
    }
    setState(() {
      _isOpening = true;
      _errorText = null;
    });
    try {
      final text = await widget.openWithPassword(_password.text);
      if (mounted) Navigator.of(context).pop(text);
    } on BackupFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isOpening = false;
        _errorText = failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Este backup tem senha'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const Text(
              'Digite a senha que foi escolhida ao salvar este backup. Pode '
              'ser diferente da senha do app.',
            ),
            PasswordField(
              controller: _password,
              label: 'Senha do backup',
              autofocus: true,
              enabled: !_isOpening,
              errorText: _errorText,
              onSubmitted: (_) => _open(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isOpening ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _isOpening ? null : _open,
          child: Text(_isOpening ? 'Abrindo…' : 'Abrir backup'),
        ),
      ],
    );
  }
}
