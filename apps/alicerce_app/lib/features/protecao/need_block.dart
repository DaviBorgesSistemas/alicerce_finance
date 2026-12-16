import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Os três blocos da cobertura de vida necessária (PRO-02).
enum NeedBlock {
  education(
    title: 'Educação e dependentes',
    description: 'Custo para formar os dependentes',
    icon: LucideIcons.graduationCap,
  ),
  lifestyle(
    title: 'Padrão de vida',
    description: 'Renda mensal × anos de reposição',
    icon: LucideIcons.banknote,
  ),
  succession(
    title: 'Sucessão patrimonial',
    description: 'ITCMD, inventário, honorários',
    icon: LucideIcons.landmark,
  );

  const NeedBlock({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  /// Quanto este bloco soma na cobertura necessária.
  Money amountIn(ProtectionCoverage coverage) => switch (this) {
    education => coverage.education,
    lifestyle => coverage.lifestyle,
    succession => coverage.succession,
  };

  /// Quanto da cobertura atual cai neste bloco (PRO-06).
  Money coveredIn(ProtectionCoverage coverage) {
    final covered = coverage.coveredByBlock;
    return switch (this) {
      education => covered.education,
      lifestyle => covered.lifestyle,
      succession => covered.succession,
    };
  }
}
