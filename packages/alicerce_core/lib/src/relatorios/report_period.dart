import '../shared/month.dart';

/// Quantos meses fechados os relatórios mostram.
enum ReportRange {
  threeMonths(3),
  sixMonths(6),
  twelveMonths(12);

  const ReportRange(this.closedMonthCount);

  final int closedMonthCount;
}

/// Os meses de um relatório: os [ReportRange.closedMonthCount] meses
/// fechados antes do mês atual e o próprio mês atual, que ainda está em
/// andamento.
///
/// O mês atual aparece nos gráficos e nas tabelas, mas as médias, a taxa de
/// poupança e o melhor mês usam só os fechados (decidido em 15/12/2026),
/// para um mês pela metade não puxar a média para baixo.
///
/// ```dart
/// final period = ReportPeriod(
///   currentMonth: Month(2026, 12),
///   range: ReportRange.sixMonths,
/// );
/// period.first; // junho de 2026
/// ```
final class ReportPeriod {
  const ReportPeriod({required this.currentMonth, required this.range});

  final Month currentMonth;
  final ReportRange range;

  Month get first => currentMonth.plus(-range.closedMonthCount);

  Month get last => currentMonth;

  /// Do mais antigo ao mês atual.
  List<Month> get months => [
    for (var month = first; !month.isAfter(last); month = month.next) month,
  ];

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.currentMonth == currentMonth &&
      other.range == range;

  @override
  int get hashCode => Object.hash(currentMonth, range);
}
