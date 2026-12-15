import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quantos meses o gráfico de evolução do patrimônio líquido mostra.
enum NetWorthRange {
  sixMonths(6, '6m'),
  twelveMonths(12, '12m'),
  twentyFourMonths(24, '24m');

  const NetWorthRange(this.months, this.label);

  final int months;
  final String label;
}

final netWorthRangeProvider =
    NotifierProvider<NetWorthRangeController, NetWorthRange>(
      NetWorthRangeController.new,
    );

/// O período escolhido no gráfico; continua igual ao sair e voltar para a
/// tela. Não grava nada.
class NetWorthRangeController extends Notifier<NetWorthRange> {
  @override
  NetWorthRange build() => NetWorthRange.sixMonths;

  void show(NetWorthRange range) => state = range;
}
