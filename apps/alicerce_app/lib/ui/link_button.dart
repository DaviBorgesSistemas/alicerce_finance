import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Link para outra tela com a setinha (`.link-btn` do protótipo):
/// "Ver contas ›", "Todos ›". Alvo de clique com 40 px de altura.
class LinkButton extends StatelessWidget {
  const LinkButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          // O texto encolhe em vez de estourar em cartões estreitos (celular).
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          const Icon(LucideIcons.chevronRight, size: 15),
        ],
      ),
    );
  }
}
