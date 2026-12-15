import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';

/// Esqueleto de uma lista enquanto os dados carregam: blocos cinza no
/// formato das linhas, no lugar de uma área em branco.
class SkeletonLines extends StatelessWidget {
  const SkeletonLines({super.key, this.count = 3, this.lineHeight = 96});

  final int count;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          spacing: 14,
          children: [
            for (var index = 0; index < count; index++)
              Container(
                height: lineHeight,
                decoration: BoxDecoration(
                  color: context.colors.surface3,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
