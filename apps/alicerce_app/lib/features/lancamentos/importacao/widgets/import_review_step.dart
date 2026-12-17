import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/form_actions.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/money_text.dart';
import '../../../../ui/notice_banner.dart';
import '../../../../ui/summary_box.dart';
import '../../payment_means_option.dart';
import '../../widgets/payment_means_field.dart';
import '../statement_import_controller.dart';
import 'import_destinations_summary.dart';
import 'import_issues_notice.dart';
import 'import_sample_entries.dart';

/// Segundo passo: a prévia do que será importado, para conferir antes de
/// gravar.
class ImportReviewStep extends StatelessWidget {
  const ImportReviewStep({
    super.key,
    required this.review,
    required this.options,
    required this.means,
    required this.invertSigns,
    required this.isImporting,
    required this.errorMessage,
    required this.onMeansChanged,
    required this.onInvertSignsChanged,
    required this.onChangeFile,
    required this.onImport,
  });

  final ReviewingFile review;
  final List<PaymentMeansOption> options;
  final PaymentMeans? means;
  final bool invertSigns;
  final bool isImporting;
  final String? errorMessage;
  final ValueChanged<PaymentMeans?> onMeansChanged;
  final ValueChanged<bool> onInvertSignsChanged;
  final VoidCallback onChangeFile;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final reading = review.reading;
    final preview = review.preview;
    final hasAccountsInFile = reading.accountHints.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _FileHeader(
          fileName: review.file.name,
          profileName: reading.profileName,
          onChangeFile: isImporting ? null : onChangeFile,
        ),
        if (hasAccountsInFile)
          ImportDestinationsSummary(
            entriesByMeans: review.entriesByMeans,
            options: options,
          ),
        if (reading.entriesWithoutAccountCount > 0)
          PaymentMeansField(
            label: hasAccountsInFile
                ? 'Lançamentos sem conta no arquivo'
                : 'Importar para',
            options: options,
            selected: means,
            onChanged: onMeansChanged,
            enabled: !isImporting,
          ),
        if (preview.isFileAlreadyImported)
          const NoticeBanner(
            icon: LucideIcons.info,
            message:
                'Este arquivo já foi importado nesta conta ou cartão. '
                'Importar de novo só traz o que faltar.',
          ),
        if (reading.isEmpty)
          const NoticeBanner(
            icon: LucideIcons.circleAlert,
            message:
                'Não encontrei lançamentos neste arquivo. Confira se é o '
                'extrato certo e se o destino é uma conta ou um cartão, '
                'como no arquivo.',
          )
        else ...[
          _Summary(review: review),
          if (!review.canImport)
            const NoticeBanner(
              icon: LucideIcons.info,
              message:
                  'Todos os lançamentos deste arquivo já estão no Alicerce.',
            ),
          ImportSampleEntries(entries: reading.entries),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Inverter sinais'),
            subtitle: const Text(
              'Use se as saídas aparecem como entradas (em verde), ou o '
              'contrário.',
            ),
            value: invertSigns,
            onChanged: isImporting ? null : onInvertSignsChanged,
          ),
        ],
        if (reading.issues.isNotEmpty)
          ImportIssuesNotice(issues: reading.issues),
        FormActions(
          saveLabel: switch (preview.newCount) {
            0 when preview.correctedCount > 0 => 'Corrigir faturas',
            0 => 'Nada novo para importar',
            1 => 'Importar 1 lançamento',
            final count => 'Importar $count lançamentos',
          },
          savingLabel: 'Importando…',
          isSaving: isImporting,
          canSave: review.canImport,
          onSave: onImport,
          errorMessage: errorMessage,
        ),
      ],
    );
  }
}

class _FileHeader extends StatelessWidget {
  const _FileHeader({
    required this.fileName,
    required this.profileName,
    required this.onChangeFile,
  });

  final String fileName;
  final String profileName;
  final VoidCallback? onChangeFile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: 12,
      children: [
        Icon(LucideIcons.fileText, color: colors.forest3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(
                  weight: FontWeight.w700,
                ).copyWith(color: colors.ink),
              ),
              Text(
                'Lido como $profileName',
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onChangeFile,
          child: const Text('Trocar arquivo'),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.review});

  final ReviewingFile review;

  @override
  Widget build(BuildContext context) {
    final reading = review.reading;
    final preview = review.preview;
    final period = reading.period;
    return SummaryBox(
      lines: [
        (
          label: 'Lançamentos novos',
          value: Text(
            '${preview.newCount}',
            style: AppTypography.number(size: 15, weight: FontWeight.w700),
          ),
        ),
        if (preview.duplicateCount > 0)
          (
            label: 'Já importados (não se repetem)',
            value: Text(
              '${preview.duplicateCount}',
              style: AppTypography.number(size: 15, weight: FontWeight.w700),
            ),
          ),
        if (preview.correctedCount > 0)
          (
            label: 'Já importados, na fatura errada (serão corrigidos)',
            value: Text(
              '${preview.correctedCount}',
              style: AppTypography.number(size: 15, weight: FontWeight.w700),
            ),
          ),
        if (period != null)
          (
            label: 'Período',
            value: Text(
              '${Formatters.date(period.$1)} a ${Formatters.date(period.$2)}',
            ),
          ),
        (
          label: 'Entradas no arquivo',
          value: MoneyText(reading.totalIncome, tone: MoneyTone.signed),
        ),
        (
          label: 'Saídas no arquivo',
          value: MoneyText(reading.totalExpense, tone: MoneyTone.signed),
        ),
      ],
    );
  }
}
