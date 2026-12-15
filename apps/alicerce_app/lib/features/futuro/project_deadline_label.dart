import 'package:alicerce_core/alicerce_core.dart';

import '../../ui/format/formatters.dart';

/// O prazo do projeto em palavras, como o protótipo: "em 3 meses",
/// "este mês" ou "concluído" (a data já passou).
String projectDeadlineLabel(Project project, DateTime today) {
  final months = project.monthsUntilTarget(today);
  if (months < 0) return 'concluído';
  if (months == 0) return 'este mês';
  return 'em ${Formatters.count(months, 'mês', 'meses')}';
}
