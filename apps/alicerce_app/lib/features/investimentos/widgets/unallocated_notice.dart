import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ui/format/formatters.dart';
import '../../../ui/notice_banner.dart';
import '../investimentos_providers.dart';

/// "Ainda falta alocar R$ X do saldo nos objetivos" (INV-03). Some quando
/// todo o saldo já tem objetivo.
class UnallocatedNotice extends ConsumerWidget {
  const UnallocatedNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unallocated = ref.watch(
      portfolioProvider.select((portfolio) => portfolio.value?.unallocated),
    );
    if (unallocated == null || !unallocated.isPositive) {
      return const SizedBox.shrink();
    }
    return NoticeBanner(
      icon: LucideIcons.info,
      message:
          'Ainda falta alocar ${Formatters.money(unallocated)} do saldo de '
          'investimentos nos objetivos abaixo. Use a coluna "Objetivo" da '
          'carteira.',
    );
  }
}
