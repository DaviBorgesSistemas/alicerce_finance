import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import 'callout.dart';

/// Dica de primeiro uso: uma frase curta com o botão "Entendi", que a
/// dispensa para sempre.
class FirstUseTip extends StatelessWidget {
  const FirstUseTip({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Callout(
      icon: LucideIcons.lightbulb,
      accent: colors.forest3,
      message: TextSpan(text: message),
      trailing: TextButton(onPressed: onDismiss, child: const Text('Entendi')),
    );
  }
}
