import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'notice_banner.dart';

/// Rodapé dos formulários do painel lateral: mensagem de erro (se houver),
/// ações secundárias à esquerda (ex.: "Excluir", "Duplicar"), "Cancelar" e
/// o botão de salvar, desativado só enquanto salva.
class FormActions extends StatelessWidget {
  const FormActions({
    super.key,
    required this.saveLabel,
    required this.isSaving,
    required this.onSave,
    this.errorMessage,
    this.leading = const [],
    this.savingLabel = 'Salvando…',
    this.canSave = true,
  });

  /// Verbo e objeto: "Salvar conta".
  final String saveLabel;

  /// O texto do botão enquanto grava: "Importando…".
  final String savingLabel;
  final bool isSaving;

  /// `false` quando não há o que salvar (ex.: nada novo para importar).
  final bool canSave;
  final VoidCallback onSave;
  final String? errorMessage;

  /// Ações do item que está sendo editado, longe do botão de salvar.
  final List<Widget> leading;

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
          spacing: 10,
          children: [
            ...leading,
            Expanded(
              // Em painéis estreitos, os botões descem para outra linha em
              // vez de estourar a largura.
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 10,
                overflowSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: isSaving || !canSave ? null : onSave,
                    child: Text(isSaving ? savingLabel : saveLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
