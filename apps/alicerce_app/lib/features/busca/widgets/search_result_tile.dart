import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/money_text.dart';
import '../key_cap.dart';
import '../search_result.dart';

/// Uma linha da lista da busca: ícone, título, detalhe e, à direita, o valor
/// do lançamento ou a tecla do atalho. [isSelected] marca a linha que o
/// `Enter` vai abrir.
class SearchResultTile extends StatefulWidget {
  const SearchResultTile({
    super.key,
    required this.result,
    required this.isSelected,
    required this.onTap,
  });

  final SearchResult result;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<SearchResultTile> createState() => _SearchResultTileState();
}

class _SearchResultTileState extends State<SearchResultTile> {
  /// Escolhida pelas setas do teclado, a linha rola a lista até aparecer
  /// inteira.
  @override
  void didUpdateWidget(SearchResultTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final result = widget.result;
    final subtitle = result.subtitle;
    final amount = result.amount;
    final shortcutKey = result.shortcutKey;
    return Material(
      color: widget.isSelected ? colors.accentSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              spacing: 12,
              children: [
                Icon(result.icon, size: 18, color: colors.forest2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(weight: FontWeight.w600),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.small().copyWith(
                            color: colors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (amount != null) MoneyText(amount, tone: MoneyTone.signed),
                if (shortcutKey != null) KeyCap(shortcutKey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
