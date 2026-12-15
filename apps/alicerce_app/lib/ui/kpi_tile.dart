import 'package:material_ui/material_ui.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_typography.dart';
import 'app_card.dart';

/// Indicador em destaque (KPI): rótulo, valor grande e uma linha de
/// contexto (ex.: comparação com o mês anterior).
///
/// Todo número importante precisa de contexto: prefira sempre preencher
/// [caption].
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.icon,
  });

  final String label;

  /// Normalmente um `MoneyText` ou um `Text` com `AppTypography.figure()`.
  final Widget value;
  final Widget? caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final icon = this.icon;
    final caption = this.caption;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 17, color: colors.forest2),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.small(
                    weight: FontWeight.w700,
                  ).copyWith(color: colors.muted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DefaultTextStyle.merge(
            style: AppTypography.figure().copyWith(color: colors.ink),
            child: value,
          ),
          if (caption != null) ...[
            const SizedBox(height: 6),
            DefaultTextStyle.merge(
              style: AppTypography.small().copyWith(color: colors.muted),
              child: caption,
            ),
          ],
        ],
      ),
    );
  }
}
