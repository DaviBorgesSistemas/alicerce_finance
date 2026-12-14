import '../shared/money.dart';
import 'card_statement.dart';
import 'credit_card.dart';

/// Percentuais do limite em uso a partir dos quais o app avisa.
const _attentionPercent = 50;
const _criticalPercent = 80;

/// Quão apertado está o limite do cartão.
enum LimitUsageLevel {
  /// Até 50% do limite.
  normal,

  /// Mais de 50% do limite.
  attention,

  /// Mais de 80% do limite.
  critical,
}

/// Situação de um cartão hoje: a fatura aberta, as faturas fechadas à
/// espera de pagamento e quanto do limite está em uso.
final class CardUsage {
  factory CardUsage({
    required CreditCard card,
    required Iterable<StatementTotals> totals,
    required DateTime today,
  }) {
    final statements = [
      for (final total in totals)
        if (total.cardId == card.id)
          CardStatement(
            cycle: card.billingDays.cycleOf(total.month),
            charged: total.charged,
            paid: total.paid,
            today: today,
          ),
    ]..sort((a, b) => a.cycle.month.compareTo(b.cycle.month));

    final openMonth = card.billingDays.statementMonthOf(today);
    final openStatement = statements
        .where((statement) => statement.cycle.month == openMonth)
        .firstOrNull;
    return CardUsage._(
      card: card,
      openStatement:
          openStatement ??
          CardStatement.empty(
            card.billingDays.cycleOf(openMonth),
            today: today,
          ),
      statementsToPay: [
        for (final statement in statements)
          if (statement.remaining.isPositive &&
              statement.status != StatementStatus.open)
            statement,
      ],
      used: Money.sum(statements.map((statement) => statement.remaining)),
    );
  }

  const CardUsage._({
    required this.card,
    required this.openStatement,
    required this.statementsToPay,
    required this.used,
  });

  final CreditCard card;

  /// A fatura que recebe as compras de hoje (vazia se não houver nenhuma).
  final CardStatement openStatement;

  /// Faturas fechadas com valor a pagar, da mais antiga para a mais nova.
  final List<CardStatement> statementsToPay;

  /// Soma do que falta pagar em todas as faturas, inclusive as parcelas
  /// que ainda vão chegar: é o que o banco desconta do limite.
  final Money used;

  Money get available => card.limit - used;

  /// Percentual do limite em uso, arredondado; 0 se o cartão não tem limite.
  int get usedPercent {
    if (!card.limit.isPositive) return 0;
    return (used.cents * 100 / card.limit.cents).round();
  }

  LimitUsageLevel get level {
    if (!card.limit.isPositive) return LimitUsageLevel.normal;
    final scaledUsed = used.cents * 100;
    if (scaledUsed > card.limit.cents * _criticalPercent) {
      return LimitUsageLevel.critical;
    }
    if (scaledUsed > card.limit.cents * _attentionPercent) {
      return LimitUsageLevel.attention;
    }
    return LimitUsageLevel.normal;
  }
}
