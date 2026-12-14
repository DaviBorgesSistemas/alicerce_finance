import 'package:flutter/widgets.dart';

/// Dois campos de formulário lado a lado, com a mesma largura.
class FieldPair extends StatelessWidget {
  const FieldPair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(child: first),
        Expanded(child: second),
      ],
    );
  }
}
