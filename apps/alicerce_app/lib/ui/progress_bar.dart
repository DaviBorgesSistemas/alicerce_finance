import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';

/// Barra de quanto já foi alcançado de uma meta (`.progress` do protótipo).
///
/// [ratio] de 0 a 1 (acima de 1 a barra fica cheia). A barra é só o
/// desenho: quem usa deve escrever o valor e o percentual ao lado, para a
/// cor e o comprimento nunca serem a única informação.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.ratio, required this.color});

  final double ratio;
  final Color color;

  static const _height = 8.0;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: ratio.clamp(0.0, 1.0),
        minHeight: _height,
        color: color,
        backgroundColor: context.colors.surface3,
      ),
    ),
  );
}
