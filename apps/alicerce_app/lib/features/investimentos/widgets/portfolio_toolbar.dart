import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../portfolio_view_controller.dart';

/// Busca por produto ou instituição e filtros por classe e objetivo, em cima
/// da tabela da carteira (INV-11).
class PortfolioToolbar extends ConsumerStatefulWidget {
  const PortfolioToolbar({super.key});

  @override
  ConsumerState<PortfolioToolbar> createState() => _PortfolioToolbarState();
}

class _PortfolioToolbarState extends ConsumerState<PortfolioToolbar> {
  late final TextEditingController _searchField;

  @override
  void initState() {
    super.initState();
    _searchField = TextEditingController(
      text: ref.read(portfolioQueryProvider).searchText,
    );
  }

  @override
  void dispose() {
    _searchField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(portfolioQueryProvider);
    final controller = ref.read(portfolioQueryProvider.notifier);
    // "Limpar filtros" esvazia o estado; o campo de texto acompanha.
    if (query.searchText.isEmpty && _searchField.text.isNotEmpty) {
      _searchField.clear();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            child: TextField(
              controller: _searchField,
              onChanged: controller.search,
              decoration: const InputDecoration(
                isDense: true,
                prefixIcon: Icon(LucideIcons.search, size: 16),
                hintText: 'Buscar produto ou instituição',
              ),
            ),
          ),
          SizedBox(
            width: 180,
            child: DropdownButtonFormField<AssetClass?>(
              key: ValueKey('class-${query.assetClass}'),
              initialValue: query.assetClass,
              isDense: true,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Classe',
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                for (final assetClass in AssetClass.values)
                  DropdownMenuItem(
                    value: assetClass,
                    child: Text(assetClass.label),
                  ),
              ],
              onChanged: controller.filterByAssetClass,
            ),
          ),
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<InvestmentGoal?>(
              key: ValueKey('goal-${query.goal}'),
              initialValue: query.goal,
              isDense: true,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Objetivo',
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todos')),
                for (final goal in InvestmentGoal.values)
                  DropdownMenuItem(value: goal, child: Text(goal.label)),
              ],
              onChanged: controller.filterByGoal,
            ),
          ),
          if (query.hasFilter)
            TextButton(
              onPressed: controller.clearFilters,
              child: const Text('Limpar filtros'),
            ),
        ],
      ),
    );
  }
}
