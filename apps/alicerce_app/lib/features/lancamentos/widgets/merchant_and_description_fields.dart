import 'package:material_ui/material_ui.dart';

import '../../../ui/field_pair.dart';

/// Onde foi e o que foi; basta um dos dois.
class MerchantAndDescriptionFields extends StatelessWidget {
  const MerchantAndDescriptionFields({
    super.key,
    required this.merchant,
    required this.description,
    required this.errorText,
    required this.onSubmitted,
    required this.enabled,
  });

  final TextEditingController merchant;
  final TextEditingController description;
  final String? errorText;
  final VoidCallback onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return FieldPair(
      first: TextFormField(
        controller: merchant,
        enabled: enabled,
        onFieldSubmitted: (_) => onSubmitted(),
        decoration: InputDecoration(
          labelText: 'Estabelecimento',
          hintText: 'Ex.: Supermercado',
          errorText: errorText,
        ),
      ),
      second: TextFormField(
        controller: description,
        enabled: enabled,
        onFieldSubmitted: (_) => onSubmitted(),
        decoration: const InputDecoration(
          labelText: 'Descrição',
          hintText: 'Ex.: Compra do mês',
        ),
      ),
    );
  }
}
