import 'package:material_ui/material_ui.dart';

import '../../app/navigation/destinations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import 'key_cap.dart';

/// Um atalho de teclado: as teclas, na ordem em que se apertam, e o que ele
/// faz.
typedef _Shortcut = ({List<String> keys, String description});

const _shortcuts = <_Shortcut>[
  (keys: ['Ctrl', 'K'], description: 'Buscar em tudo'),
  (keys: ['/'], description: 'Buscar em tudo'),
  (keys: ['N'], description: 'Novo lançamento'),
  (keys: ['T'], description: 'Nova transferência entre contas'),
  (keys: ['G', 'depois uma letra'], description: 'Ir para uma tela'),
  (keys: ['?'], description: 'Mostrar esta ajuda'),
  (keys: ['Esc'], description: 'Fechar painel ou janela'),
];

/// A lista de atalhos de teclado, com a letra de cada tela do "G, depois
/// uma letra".
Future<void> showShortcutsHelp(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const _ShortcutsHelpDialog(),
);

class _ShortcutsHelpDialog extends StatelessWidget {
  const _ShortcutsHelpDialog();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      title: const Text('Atalhos de teclado'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final shortcut in _shortcuts)
                _ShortcutLine(
                  description: shortcut.description,
                  keys: shortcut.keys,
                ),
              const SizedBox(height: 6),
              Text(
                'Ir para uma tela (G, depois a letra)',
                style: AppTypography.small(
                  weight: FontWeight.w700,
                ).copyWith(color: colors.ink2),
              ),
              for (final destination in Destination.values)
                if (destination.goToKey != null)
                  _ShortcutLine(
                    description: destination.label,
                    keys: ['G', destination.goToKey!.toUpperCase()],
                  ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}

class _ShortcutLine extends StatelessWidget {
  const _ShortcutLine({required this.description, required this.keys});

  final String description;
  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(child: Text(description, style: AppTypography.body())),
        Row(spacing: 4, children: [for (final key in keys) KeyCap(key)]),
      ],
    );
  }
}
