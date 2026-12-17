import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation/destinations.dart';
import '../../../ui/load_error.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/skeleton_lines.dart';
import '../lancamentos_controller.dart';
import '../lancamentos_providers.dart';
import '../payment_means_option.dart';
import 'statement_import_controller.dart';
import 'widgets/import_accounts_dialog.dart';
import 'widgets/import_choose_step.dart';
import 'widgets/import_result_message.dart';
import 'widgets/import_review_step.dart';

/// Painel "Importar extrato": escolher o destino e o arquivo, conferir a
/// prévia e importar.
Future<void> showImportStatementPanel(BuildContext context) =>
    showSidePanel<void>(
      context,
      title: 'Importar extrato',
      width: 560,
      body: const _ImportPanelBody(),
    );

class _ImportPanelBody extends ConsumerWidget {
  const _ImportPanelBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(paymentMeansOptionsProvider);
    if (options.hasError) {
      return LoadError(
        message: 'Não foi possível carregar as contas e cartões.',
        onRetry: () => ref.invalidate(paymentMeansOptionsProvider),
      );
    }
    final loaded = options.value;
    if (loaded == null) return const SkeletonLines(count: 3, lineHeight: 44);

    final state = ref.watch(statementImportControllerProvider);
    final controller = ref.read(statementImportControllerProvider.notifier);
    return switch (state.step) {
      ChoosingFile() || MissingAccounts() => ImportChooseStep(
        options: loaded,
        means: state.means,
        errorMessage: state.errorMessage,
        onMeansChanged: (means) {
          if (means != null) controller.selectMeans(means).ignore();
        },
        onPickFile: () => _pickFile(context, ref, loaded).ignore(),
        onOpenAccounts: () {
          Navigator.of(context).pop();
          context.go(Destination.contas.path);
        },
      ),
      ReadingFile() => const _ReadingFile(),
      final ReviewingFile review => ImportReviewStep(
        review: review,
        options: loaded,
        means: state.means,
        invertSigns: state.invertSigns,
        isImporting: state.isImporting,
        errorMessage: state.errorMessage,
        onMeansChanged: (means) {
          if (means != null) controller.selectMeans(means).ignore();
        },
        onInvertSignsChanged: (isInverted) =>
            controller.setInvertSigns(isInverted: isInverted).ignore(),
        onChangeFile: controller.discardFile,
        onImport: () => _import(context, ref, review),
      ),
    };
  }

  /// Lê o arquivo escolhido e, se faltar alguma conta, pergunta por ela
  /// antes de seguir para a prévia.
  Future<void> _pickFile(
    BuildContext context,
    WidgetRef ref,
    List<PaymentMeansOption> options,
  ) async {
    final controller = ref.read(statementImportControllerProvider.notifier);
    await controller.pickFile();
    if (!context.mounted) return;
    final state = ref.read(statementImportControllerProvider);
    final missing = state.step;
    if (missing is! MissingAccounts) return;

    final choice = await showImportAccountsDialog(
      context,
      missing: missing,
      options: options,
      defaultMeans: state.means,
    );
    if (!context.mounted) return;
    if (choice == null) return controller.discardFile();
    await controller.useAccounts(choice);
  }

  /// Grava, fecha o painel, abre na tabela o mês importado e avisa o
  /// resultado, com atalho para categorizar o que ficou sem categoria.
  Future<void> _import(
    BuildContext context,
    WidgetRef ref,
    ReviewingFile review,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final lancamentos = ref.read(lancamentosControllerProvider.notifier);
    final result = await ref
        .read(statementImportControllerProvider.notifier)
        .confirm();
    if (result == null) return;

    navigator.pop();
    final period = review.reading.period;
    if (period != null) lancamentos.showMonth(Month.of(period.$2));
    final uncategorizedCount = result.insertedCount - result.categorizedCount;
    messenger.showSnackBar(
      SnackBar(
        content: Text(importResultMessage(result)),
        action: uncategorizedCount == 0
            ? null
            : SnackBarAction(
                label: 'Categorizar',
                onPressed: lancamentos.showOnlyUncategorized,
              ),
      ),
    );
  }
}

class _ReadingFile extends StatelessWidget {
  const _ReadingFile();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Semantics(
        liveRegion: true,
        child: const Column(
          spacing: 16,
          children: [CircularProgressIndicator(), Text('Lendo o extrato…')],
        ),
      ),
    );
  }
}
