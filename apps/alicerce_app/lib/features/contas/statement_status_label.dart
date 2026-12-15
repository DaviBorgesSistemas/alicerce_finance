import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';

/// Texto, ícone e cor de cada situação da fatura. O texto e o ícone dizem o
/// mesmo que a cor.
extension StatementStatusLabel on StatementStatus {
  String get label => switch (this) {
    StatementStatus.open => 'Aberta',
    StatementStatus.closed => 'Fechada',
    StatementStatus.overdue => 'Atrasada',
    StatementStatus.paid => 'Paga',
  };

  IconData get icon => switch (this) {
    StatementStatus.open => LucideIcons.clock,
    StatementStatus.closed => LucideIcons.lock,
    StatementStatus.overdue => LucideIcons.circleAlert,
    StatementStatus.paid => LucideIcons.circleCheck,
  };

  Color colorIn(AppColors colors) => switch (this) {
    StatementStatus.open => colors.muted,
    StatementStatus.closed => colors.blue,
    StatementStatus.overdue => colors.negative,
    StatementStatus.paid => colors.positive,
  };
}
