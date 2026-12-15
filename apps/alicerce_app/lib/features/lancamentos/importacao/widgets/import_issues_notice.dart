import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/format/formatters.dart';
import '../../../../ui/notice_banner.dart';

/// Quantas linhas ignoradas a lista mostra.
const _shownIssues = 5;

/// Aviso das linhas do arquivo que não foram lidas, com o número de cada
/// uma para o usuário achar no arquivo.
class ImportIssuesNotice extends StatelessWidget {
  const ImportIssuesNotice({super.key, required this.issues});

  final List<StatementIssue> issues;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shown = issues.take(_shownIssues).toList();
    final hiddenCount = issues.length - shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        NoticeBanner(
          icon: LucideIcons.triangleAlert,
          message:
              '${Formatters.count(issues.length, 'linha ignorada', 'linhas ignoradas')} '
              'por problema no arquivo. As demais foram lidas.',
        ),
        for (final issue in shown)
          Text(
            'Linha ${issue.lineNumber}: ${issue.message}',
            style: AppTypography.small().copyWith(color: colors.ink2),
          ),
        if (hiddenCount > 0)
          Text(
            'e mais $hiddenCount',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}
