import '../shared/money.dart';
import '../shared/month.dart';
import '../shared/stored_date.dart';
import 'statement_cycle.dart';

/// Soma dos lançamentos de uma fatura, como o banco de dados entrega.
final class StatementTotals {
  const StatementTotals({
    required this.cardId,
    required this.month,
    required this.charged,
    required this.paid,
  });

  final String cardId;

  /// Mês da fatura (o do vencimento).
  final Month month;

  /// Compras menos estornos, positivo.
  final Money charged;

  /// Quanto já foi pago pelos pagamentos de fatura, positivo.
  final Money paid;
}

/// Em que ponto da vida a fatura está.
enum StatementStatus {
  /// Ainda recebe compras (hoje é até o dia do fechamento).
  open,

  /// Fechou e espera o pagamento, dentro do prazo.
  closed,

  /// Passou do vencimento com valor a pagar.
  overdue,

  /// Tem compras e nada mais a pagar.
  paid,
}

/// Uma fatura do cartão: o ciclo, quanto foi gasto, quanto já foi pago e
/// em que estado ela está hoje.
final class CardStatement {
  CardStatement({
    required this.cycle,
    required this.charged,
    required this.paid,
    required DateTime today,
  }) : status = _statusOf(cycle, charged - paid, charged, dateOnly(today));

  /// A fatura sem nenhum lançamento ainda.
  factory CardStatement.empty(
    StatementCycle cycle, {
    required DateTime today,
  }) => CardStatement(
    cycle: cycle,
    charged: Money.zero,
    paid: Money.zero,
    today: today,
  );

  final StatementCycle cycle;

  /// Compras menos estornos, positivo.
  final Money charged;
  final Money paid;
  final StatementStatus status;

  /// Quanto falta pagar; nunca negativo (pagamento a mais não vira dívida).
  Money get remaining {
    final difference = charged - paid;
    return difference.isPositive ? difference : Money.zero;
  }

  static StatementStatus _statusOf(
    StatementCycle cycle,
    Money remaining,
    Money charged,
    DateTime today,
  ) {
    if (charged.isPositive && !remaining.isPositive) {
      return StatementStatus.paid;
    }
    if (remaining.isPositive && today.isAfter(cycle.dueDate)) {
      return StatementStatus.overdue;
    }
    if (today.isAfter(cycle.closingDate)) return StatementStatus.closed;
    return StatementStatus.open;
  }
}
