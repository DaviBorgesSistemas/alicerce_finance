import 'package:material_ui/material_ui.dart';

/// Mostra [child] normalmente; se o espaço for menor que [minWidth] (tabelas
/// no celular), mantém essa largura e deixa deslizar para os lados, como as
/// tabelas do protótipo.
class ScrollIfNarrow extends StatelessWidget {
  const ScrollIfNarrow({
    super.key,
    required this.minWidth,
    required this.child,
  });

  final double minWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= minWidth) return child;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: minWidth, child: child),
      );
    },
  );
}
