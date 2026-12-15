import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

/// O que está sendo lançado.
enum EntryKind {
  expense('Saída'),
  income('Entrada'),
  transfer('Transferência');

  const EntryKind(this.label);

  final String label;

  static EntryKind of(TransactionDirection direction) => switch (direction) {
    TransactionDirection.expense => expense,
    TransactionDirection.income => income,
  };

  /// `null` para a transferência, que tem formulário próprio.
  TransactionDirection? get direction => switch (this) {
    expense => TransactionDirection.expense,
    income => TransactionDirection.income,
    transfer => null,
  };
}

/// Saída, entrada ou transferência, no topo do painel de lançamento.
/// Saída fica vermelha e entrada verde, além do texto.
class EntryKindSelector extends StatelessWidget {
  const EntryKindSelector({
    super.key,
    required this.kinds,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final List<EntryKind> kinds;
  final EntryKind selected;
  final ValueChanged<EntryKind> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedColor = switch (selected) {
      EntryKind.expense => colors.negative,
      EntryKind.income => colors.positive,
      EntryKind.transfer => colors.blue,
    };
    return SegmentedButton<EntryKind>(
      showSelectedIcon: false,
      segments: [
        for (final kind in kinds)
          ButtonSegment(value: kind, label: Text(kind.label)),
      ],
      selected: {selected},
      onSelectionChanged: enabled
          ? (selection) => onSelected(selection.single)
          : null,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: selectedColor.withValues(alpha: 0.12),
        selectedForegroundColor: selectedColor,
        side: BorderSide(color: colors.line2),
        // Os segmentos têm a largura do maior ("Transferência"); com o
        // recuo padrão, os três não cabem no painel.
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }
}
