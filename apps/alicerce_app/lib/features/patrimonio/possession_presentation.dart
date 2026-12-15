import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ícone de cada tipo de bem.
IconData possessionIconOf(PossessionType type) => switch (type) {
  PossessionType.realEstate => LucideIcons.house,
  PossessionType.vehicle => LucideIcons.car,
  PossessionType.other => LucideIcons.box,
};

/// Ícone de cada tipo de dívida.
IconData debtIconOf(DebtType type) => switch (type) {
  DebtType.financing => LucideIcons.car,
  DebtType.loan => LucideIcons.receipt,
};
