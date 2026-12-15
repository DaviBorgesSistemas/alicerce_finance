import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/navigation/destinations.dart';
import '../../../ui/empty_state.dart';
import '../../../ui/load_error.dart';
import '../../../ui/side_panel.dart';
import '../../../ui/skeleton_lines.dart';
import '../lancamentos_controller.dart';
import '../lancamentos_providers.dart';
import 'statement_import_controller.dart';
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
    if (loaded.isEmpty) return const _NoMeansYet();

    final state = ref.watch(statementImportControllerProvider);
    final controller = ref.read(statementImportControllerProvider.notifier);
    return switch (state.step) {
      ChoosingFile() => ImportChooseStep(
        options: loaded,
        means: state.means,
        errorMessage: state.errorMessage,
        onMeansChanged: (means) {
          if (means != null) controller.selectMeans(means).ignore();
        },
        onPickFile: () => controller.pickFile().ignore(),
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

class _NoMeansYet extends StatelessWidget {
  const _NoMeansYet();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: LucideIcons.wallet,
      message:
          'Para importar, cadastre primeiro a conta ou o cartão do extrato.\n'
          'Os lançamentos importados entram nele.',
      action: FilledButton.icon(
        onPressed: () {
          Navigator.of(context).pop();
          context.go(Destination.contas.path);
        },
        icon: const Icon(LucideIcons.wallet, size: 18),
        label: const Text('Ir para Contas e cartões'),
      ),
    );
  }
}
