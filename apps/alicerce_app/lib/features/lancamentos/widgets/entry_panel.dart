import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/side_panel.dart';
import 'entry_kind_selector.dart';
import 'transaction_form.dart';
import 'transfer_form.dart';

/// Painel de novo lançamento: saída, entrada ou transferência.
/// [draft] ou [transferDraft] trazem dados já preenchidos (ex.: ao
/// duplicar); com [startsAsTransfer], abre na transferência.
Future<void> showNewEntryPanel(
  BuildContext context, {
  TransactionDraft? draft,
  TransferDraft? transferDraft,
  bool startsAsTransfer = false,
}) => showSidePanel<void>(
  context,
  title: 'Novo lançamento',
  width: _panelWidth,
  body: _EntryPanelBody(
    kinds: EntryKind.values,
    initialKind: startsAsTransfer || transferDraft != null
        ? EntryKind.transfer
        : EntryKind.of(draft?.direction ?? TransactionDirection.expense),
    transactionDraft: draft,
    transferDraft: transferDraft,
  ),
);

/// Painel de edição de uma entrada ou saída.
Future<void> showEditTransactionPanel(
  BuildContext context, {
  required Transaction transaction,
  required VoidCallback onDelete,
  required VoidCallback onDuplicate,
}) => showSidePanel<void>(
  context,
  title: 'Editar lançamento',
  width: _panelWidth,
  body: _EntryPanelBody(
    kinds: const [EntryKind.expense, EntryKind.income],
    initialKind: EntryKind.of(transaction.toDraft().direction),
    existing: transaction,
    onDelete: onDelete,
    onDuplicate: onDuplicate,
  ),
);

/// Painel de edição de uma transferência (os dois lados juntos).
Future<void> showEditTransferPanel(
  BuildContext context, {
  required String transferId,
  required TransferDraft draft,
  required VoidCallback onDelete,
}) => showSidePanel<void>(
  context,
  title: 'Editar transferência',
  width: _panelWidth,
  body: TransferForm(
    transferId: transferId,
    initialDraft: draft,
    onDelete: onDelete,
  ),
);

const _panelWidth = 520.0;

class _EntryPanelBody extends StatefulWidget {
  const _EntryPanelBody({
    required this.kinds,
    required this.initialKind,
    this.existing,
    this.transactionDraft,
    this.transferDraft,
    this.onDelete,
    this.onDuplicate,
  });

  final List<EntryKind> kinds;
  final EntryKind initialKind;
  final Transaction? existing;
  final TransactionDraft? transactionDraft;
  final TransferDraft? transferDraft;
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;

  @override
  State<_EntryPanelBody> createState() => _EntryPanelBodyState();
}

class _EntryPanelBodyState extends State<_EntryPanelBody> {
  late EntryKind _kind = widget.initialKind;

  @override
  Widget build(BuildContext context) {
    final direction = _kind.direction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        EntryKindSelector(
          kinds: widget.kinds,
          selected: _kind,
          onSelected: (kind) => setState(() => _kind = kind),
        ),
        if (direction == null)
          TransferForm(initialDraft: widget.transferDraft)
        else
          TransactionForm(
            direction: direction,
            onDirectionChanged: (direction) =>
                setState(() => _kind = EntryKind.of(direction)),
            existing: widget.existing,
            initialDraft: widget.transactionDraft,
            onDelete: widget.onDelete,
            onDuplicate: widget.onDuplicate,
          ),
      ],
    );
  }
}
