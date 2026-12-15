import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session/repositories.dart';
import '../../ui/category_picker.dart';
import '../../ui/format/formatters.dart';
import '../../ui/undo_snack_bar.dart';
import '../categorias/categories_provider.dart';
import 'lancamentos_controller.dart';
import 'widgets/apply_to_similar_dialog.dart';
import 'widgets/entry_panel.dart';
import 'widgets/tag_dialog.dart';

/// O que se faz com lançamentos pela tabela, pela barra de seleção e pelos
/// painéis: editar, duplicar, excluir, categorizar e marcar com tag.
///
/// Lê as dependências na criação, para continuar funcionando depois que o
/// widget que pediu a ação sai da tela (ex.: o painel fechou).
final class TransactionActions {
  TransactionActions(WidgetRef ref)
    : _repository = ref.read(transactionRepositoryProvider),
      _rules = ref.read(categorizationRuleRepositoryProvider),
      _controller = ref.read(lancamentosControllerProvider.notifier),
      _categories = ref.read(categoriesProvider).value ?? const [],
      _today = ref.read(clockProvider)();

  final TransactionRepository _repository;
  final CategorizationRuleRepository _rules;
  final LancamentosController _controller;
  final List<Category> _categories;
  final DateTime _today;

  /// Abre o painel de edição; numa transferência, edita os dois lados.
  Future<void> edit(BuildContext context, Transaction transaction) async {
    if (transaction.isStatementPayment) {
      return _explainStatementPayment(context);
    }
    final transferId = transaction.transferId;
    if (transferId == null) {
      return showEditTransactionPanel(
        context,
        transaction: transaction,
        onDelete: () => delete(context, [transaction.id]),
        onDuplicate: () => duplicate(context, transaction),
      );
    }
    final draft = await _repository.findTransfer(transferId);
    if (!context.mounted) return;
    return showEditTransferPanel(
      context,
      transferId: transferId,
      draft: draft,
      onDelete: () => delete(context, [transaction.id]),
    );
  }

  /// Abre um lançamento novo com os mesmos dados. No mês atual, a data
  /// passa a ser hoje (o mais comum é repetir uma compra de dias atrás).
  Future<void> duplicate(BuildContext context, Transaction transaction) async {
    if (transaction.isStatementPayment) {
      return _explainStatementPayment(context);
    }
    final date = _duplicateDate(transaction.date);
    final transferId = transaction.transferId;
    if (transferId == null) {
      return showNewEntryPanel(
        context,
        draft: transaction.toDraft().withDate(date),
      );
    }
    final transfer = await _repository.findTransfer(transferId);
    if (!context.mounted) return;
    return showNewEntryPanel(context, transferDraft: transfer.withDate(date));
  }

  /// Exclui na hora e oferece "Desfazer", em vez de pedir confirmação.
  Future<void> delete(BuildContext context, List<String> ids) async {
    final messenger = ScaffoldMessenger.of(context);
    final List<String> deleted;
    try {
      deleted = await _repository.delete(ids);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível excluir. Tente de novo.'),
        ),
      );
      return;
    }
    _controller.clearSelection();
    showUndoSnackBarOn(
      messenger,
      message: deleted.length == 1
          ? 'Lançamento excluído.'
          : '${Formatters.count(deleted.length, 'lançamento', 'lançamentos')} '
                'excluídos.',
      onUndo: () => _repository.restore(deleted),
    );
  }

  /// Escolhe a categoria no seletor e aplica a todos de [ids]. Com um só
  /// lançamento e uma [similarityKey], oferece aplicar a mesma categoria aos
  /// outros sem categoria parecidos.
  Future<void> categorize(
    BuildContext context,
    List<String> ids, {
    String? currentCategoryId,
    SimilarityKey? similarityKey,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    // A linha pode sair da tela ao ser categorizada (filtro "sem categoria");
    // o navegador continua de pé para abrir a pergunta.
    final navigator = Navigator.of(context);
    final picked = await showCategoryPicker(
      context,
      options: selectableCategoryOptions(_categories),
      selectedId: currentCategoryId,
    );
    if (picked == null) return;
    try {
      await _repository.setCategory(ids, picked.id);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível categorizar. Tente de novo.'),
        ),
      );
      return;
    }
    if (ids.length == 1) {
      if (similarityKey != null) {
        await _offerToApplyToSimilar(
          navigator,
          messenger,
          key: similarityKey,
          category: picked,
        );
      }
      return;
    }
    _controller.clearSelection();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${Formatters.count(ids.length, 'lançamento', 'lançamentos')} '
          'em ${picked.name}.',
        ),
      ),
    );
  }

  /// Pergunta a tag e acrescenta a todos de [ids].
  Future<void> addTag(BuildContext context, List<String> ids) async {
    final messenger = ScaffoldMessenger.of(context);
    final tag = await showTagDialog(
      context,
      title: ids.length == 1
          ? 'Adicionar tag'
          : 'Adicionar tag a ${Formatters.count(ids.length, 'lançamento', 'lançamentos')}',
    );
    if (tag == null) return;
    try {
      await _repository.addTag(ids, tag);
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível adicionar a tag. Tente de novo.'),
        ),
      );
      return;
    }
    if (ids.length > 1) _controller.clearSelection();
  }

  /// Depois de categorizar um lançamento: acha os sem categoria parecidos e,
  /// se o usuário aceitar, categoriza todos e guarda uma regra para os
  /// próximos (importação).
  Future<void> _offerToApplyToSimilar(
    NavigatorState navigator,
    ScaffoldMessengerState messenger, {
    required SimilarityKey key,
    required CategoryOption category,
  }) async {
    try {
      final similarIds = await _repository.findUncategorizedMatching(key);
      if (similarIds.isEmpty || !navigator.mounted) return;
      final shouldApply = await showApplyToSimilarDialog(
        // O navegador foi conferido logo acima; ele vive mais que a linha.
        // ignore: use_build_context_synchronously
        navigator.context,
        count: similarIds.length,
        categoryName: category.name,
      );
      if (!shouldApply) return;
      await _repository.setCategory(similarIds, category.id);
      await _rules.remember(key, category.id);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${Formatters.count(similarIds.length, 'lançamento', 'lançamentos')} '
            'em ${category.name}.',
          ),
        ),
      );
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível aplicar aos semelhantes. Tente de novo.',
          ),
        ),
      );
    }
  }

  /// O pagamento de fatura mexe em duas contas e na fatura; mudar um valor
  /// ali pede refazer o pagamento.
  void _explainStatementPayment(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pagamento de fatura não se edita. Exclua e pague de novo em '
            'Contas e cartões.',
          ),
        ),
      );

  DateTime _duplicateDate(DateTime original) {
    final isCurrentMonth = Month.of(_today).contains(original);
    return isCurrentMonth && _today.isAfter(original) ? _today : original;
  }
}
