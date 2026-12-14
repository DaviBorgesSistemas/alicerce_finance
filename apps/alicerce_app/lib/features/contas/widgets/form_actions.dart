import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../ui/notice_banner.dart';

/// Rodapé dos formulários do painel lateral: mensagem de erro (se houver),
/// "Cancelar" e o botão de salvar, desativado só enquanto salva.
class FormActions extends StatelessWidget {
  const FormActions({
    super.key,
    required this.saveLabel,
    required this.isSaving,
    required this.onSave,
    this.errorMessage,
  });

  /// Verbo e objeto: "Salvar conta".
  final String saveLabel;
  final bool isSaving;
  final VoidCallback onSave;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final errorMessage = this.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (errorMessage != null)
          NoticeBanner(
            icon: LucideIcons.circleAlert,
            isError: true,
            message: errorMessage,
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 10,
          children: [
            OutlinedButton(
              onPressed: isSaving ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: isSaving ? null : onSave,
              child: Text(isSaving ? 'Salvando…' : saveLabel),
            ),
          ],
        ),
      ],
    );
  }
}
