import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../protecao_providers.dart';

/// As abas "Família" e uma por titular (PRO-01).
class HolderTabs extends ConsumerWidget {
  const HolderTabs({super.key, required this.view});

  final ProtectionView view;

  /// O [SegmentedButton] não aceita valor nulo: a visão da família usa este
  /// texto vazio, que nunca é id de pessoa.
  static const _familyKey = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SegmentedButton<String>(
        segments: [
          const ButtonSegment(value: _familyKey, label: Text('Família')),
          for (final holder in view.holders)
            ButtonSegment(value: holder.id, label: Text(holder.name)),
        ],
        selected: {view.selectedHolder?.id ?? _familyKey},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => ref
            .read(protectionTabProvider.notifier)
            .show(selection.single == _familyKey ? null : selection.single),
      ),
    );
  }
}
