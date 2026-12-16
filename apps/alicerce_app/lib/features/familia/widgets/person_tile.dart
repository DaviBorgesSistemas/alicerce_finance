import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';

/// Uma pessoa na lista do Perfil: inicial, nome, idade, a renda média (só
/// titulares) e o botão de editar.
class PersonTile extends StatelessWidget {
  const PersonTile({
    super.key,
    required this.person,
    required this.today,
    required this.onEdit,
    this.averageIncome,
  });

  final Person person;
  final DateTime today;
  final VoidCallback onEdit;

  /// Renda média por mês; `null` = não mostrar (dependente ou sem renda).
  final Money? averageIncome;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final age = person.ageOn(today);
    final income = averageIncome;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.minimumTapTarget),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colors.accentSoft,
            child: Text(
              person.name.characters.first.toUpperCase(),
              style: AppTypography.small(
                weight: FontWeight.w800,
              ).copyWith(color: colors.forest2),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.name,
                  style: AppTypography.body(weight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  [
                    age == null
                        ? 'Sem data de nascimento'
                        : Formatters.count(age, 'ano', 'anos'),
                    if (income != null)
                      'renda média ${Formatters.money(income)} por mês',
                  ].join(' · '),
                  style: AppTypography.small().copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar ${person.name}',
            icon: const Icon(LucideIcons.pencil, size: 17),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}
