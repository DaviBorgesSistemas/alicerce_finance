import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

/// Marca da parcela ao lado do nome: "2/10".
class InstallmentBadge extends StatelessWidget {
  const InstallmentBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'parcela $label',
      excludeSemantics: true,
      child: _Pill(
        background: colors.surface3,
        child: Text(
          label,
          style: AppTypography.number(
            size: 11,
            weight: FontWeight.w600,
          ).copyWith(color: colors.ink2),
        ),
      ),
    );
  }
}

/// Marca de transferência entre contas ao lado do nome.
class TransferBadge extends StatelessWidget {
  const TransferBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: 'Transferência entre contas: não conta como gasto nem renda',
      child: _Pill(
        background: colors.blue.withValues(alpha: 0.12),
        child: Icon(LucideIcons.arrowRightLeft, size: 12, color: colors.blue),
      ),
    );
  }
}

/// Marca de pagamento de fatura de cartão ao lado do nome.
class StatementPaymentBadge extends StatelessWidget {
  const StatementPaymentBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: 'Pagamento de fatura: não conta como gasto nem renda',
      child: _Pill(
        background: colors.blue.withValues(alpha: 0.12),
        child: Icon(LucideIcons.creditCard, size: 12, color: colors.blue),
      ),
    );
  }
}

/// Tags do lançamento como etiquetas, com o "+" para acrescentar.
class TagChips extends StatelessWidget {
  const TagChips({super.key, required this.tags, required this.onAdd});

  final List<String> tags;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: 4,
      children: [
        for (final tag in tags.take(2))
          Flexible(
            child: _Pill(
              background: colors.limeSoft,
              child: Text(
                tag,
                style: AppTypography.small(
                  weight: FontWeight.w600,
                ).copyWith(color: colors.forest2),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        if (tags.length > 2)
          Text(
            '+${tags.length - 2}',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
        IconButton(
          tooltip: 'Adicionar tag',
          visualDensity: VisualDensity.compact,
          icon: Icon(LucideIcons.plus, size: 15, color: colors.muted),
          onPressed: onAdd,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: child,
    );
  }
}
