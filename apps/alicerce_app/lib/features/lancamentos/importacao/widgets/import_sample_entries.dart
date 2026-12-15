import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/money_text.dart';

/// Quantos lançamentos a prévia mostra antes de "e mais N".
const _sampleSize = 6;

/// Os primeiros lançamentos do arquivo, para o usuário reconhecer o extrato.
class ImportSampleEntries extends StatelessWidget {
  const ImportSampleEntries({super.key, required this.entries});

  final List<StatementEntry> entries;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shown = entries.take(_sampleSize).toList();
    final hiddenCount = entries.length - shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          'Primeiros lançamentos',
          style: AppTypography.overline().copyWith(color: colors.muted),
        ),
        for (final entry in shown)
          Row(
            spacing: 12,
            children: [
              Text(
                Formatters.dayAndMonth(entry.date),
                style: AppTypography.small().copyWith(color: colors.muted),
              ),
              Expanded(
                child: Text(
                  entry.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body().copyWith(color: colors.ink),
                ),
              ),
              MoneyText(entry.amount, tone: MoneyTone.signed),
            ],
          ),
        if (hiddenCount > 0)
          Text(
            'e mais ${Formatters.count(hiddenCount, 'lançamento', 'lançamentos')}',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}
