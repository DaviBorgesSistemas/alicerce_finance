import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ícone de cada tipo de apólice.
IconData insuranceIconOf(InsuranceType type) => switch (type) {
  InsuranceType.life => LucideIcons.heart,
  InsuranceType.health => LucideIcons.heartPulse,
  InsuranceType.auto => LucideIcons.car,
  InsuranceType.home => LucideIcons.house,
  InsuranceType.travel => LucideIcons.plane,
  InsuranceType.other => LucideIcons.shield,
};
