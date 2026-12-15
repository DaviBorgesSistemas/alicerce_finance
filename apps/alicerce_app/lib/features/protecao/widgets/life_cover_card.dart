import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/app_card.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_text.dart';
import '../../../ui/progress_bar.dart';
import '../protecao_providers.dart';

/// "Proteção de vida": quanto de cobertura a família precisa, quanto as
/// apólices de vida já cobrem e quanto falta (PRO-02, PRO-04).
class LifeCoverCard extends StatelessWidget {
  const LifeCoverCard({super.key, required this.view});

  final ProtectionView view;

  @override
  Widget build(BuildContext context) {
    final holder = view.selectedHolder;
    final coverage = view.coverage;
    return AppCard(
      title: holder == null
          ? 'Proteção de vida total'
          : 'Proteção de vida · ${holder.name}',
      child: coverage.hasNoNeed
          ? _NoNeedYet(view: view)
          : _Progress(coverage: coverage),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.coverage});

  final ProtectionCoverage coverage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final percent = Formatters.percent(coverage.coveredRatio);
    return Semantics(
      container: true,
      label:
          'Cobertura necessária ${Formatters.money(coverage.needed)}. '
          'Cobertura atual ${Formatters.money(coverage.currentCover)}, '
          '$percent. ${_gapSentence(coverage)}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              'Cobertura necessária',
              style: AppTypography.small().copyWith(color: colors.muted),
            ),
            MoneyText(coverage.needed, size: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Figure(
                    label: 'Cobertura atual',
                    value: MoneyText(coverage.currentCover, size: 15),
                    detail: percent,
                  ),
                ),
                _Figure(
                  label: 'Descoberto',
                  alignment: CrossAxisAlignment.end,
                  value: MoneyText(
                    coverage.gap,
                    size: 15,
                    color: coverage.gap.isPositive
                        ? colors.negative
                        : colors.positive,
                  ),
                  detail: coverage.gap.isPositive ? null : 'Tudo coberto',
                  detailIcon: coverage.gap.isPositive
                      ? null
                      : LucideIcons.circleCheck,
                ),
              ],
            ),
            ProgressBar(ratio: coverage.coveredRatio, color: colors.forest3),
          ],
        ),
      ),
    );
  }

  static String _gapSentence(ProtectionCoverage coverage) =>
      coverage.gap.isPositive
      ? 'Descoberto ${Formatters.money(coverage.gap)}.'
      : 'Tudo coberto.';
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    this.detail,
    this.detailIcon,
    this.alignment = CrossAxisAlignment.start,
  });

  final String label;
  final Widget value;
  final String? detail;
  final IconData? detailIcon;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final detail = this.detail;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, style: AppTypography.small().copyWith(color: colors.muted)),
        value,
        if (detail != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (detailIcon != null)
                Icon(detailIcon, size: 14, color: colors.positive),
              Text(
                detail,
                style: AppTypography.small(
                  weight: FontWeight.w600,
                ).copyWith(color: colors.ink2),
              ),
            ],
          ),
      ],
    );
  }
}

/// Ainda não há cobertura necessária configurada: diz o que fazer.
class _NoNeedYet extends StatelessWidget {
  const _NoNeedYet({required this.view});

  final ProtectionView view;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final holder = view.selectedHolder;
    final message = holder == null
        ? 'Ainda não há cobertura necessária configurada. Escolha um titular '
              'acima para informar quanto a família precisa para educação, '
              'padrão de vida e sucessão.'
        : 'Ainda não há cobertura necessária para ${holder.name}. Use '
              '"Configurar cobertura" nos blocos abaixo.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(message, style: AppTypography.body().copyWith(color: colors.ink2)),
        if (view.coverage.currentCover.isPositive)
          Text(
            'Cobertura atual das apólices de vida: '
            '${Formatters.money(view.coverage.currentCover)}.',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}
