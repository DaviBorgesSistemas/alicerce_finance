import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/category_bubble.dart';
import '../../../ui/category_picker.dart';
import '../../../ui/hex_color.dart';
import '../../../ui/money_text.dart';
import '../agenda_event_texts.dart';
import '../agenda_providers.dart';
import '../../protecao/insurance_presentation.dart';
import 'calendar_day_cell.dart' show debtColorOf, policyColorOf;

/// Uma linha de lista da agenda: ícone, título, detalhe e valor. Clicar faz
/// o que o evento pede (lançar o previsto, abrir a fatura).
class AgendaEventRow extends StatelessWidget {
  const AgendaEventRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.onTap,
    this.amount,
    this.isAlert = false,
  });

  final Widget leading;
  final String title;
  final String subtitle;

  /// Tudo o que a linha diz, numa frase, para leitores de tela.
  final String semanticsLabel;
  final VoidCallback onTap;

  /// `null` = evento sem valor (fechamento de fatura).
  final Money? amount;

  /// Pede atenção (fatura atrasada): o detalhe fica vermelho, e o texto dele
  /// já diz o porquê.
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final amount = this.amount;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            child: Row(
              spacing: 12,
              children: [
                leading,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(weight: FontWeight.w600),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTypography.small(
                              weight: isAlert
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ).copyWith(
                              color: isAlert ? colors.negative : colors.muted,
                            ),
                      ),
                    ],
                  ),
                ),
                if (amount != null) MoneyText(amount, tone: MoneyTone.signed),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O ícone do evento: a categoria do previsto ou um cartão na cor do
/// cartão de crédito.
class AgendaEventBubble extends StatelessWidget {
  const AgendaEventBubble({
    super.key,
    required this.event,
    required this.category,
    this.size = 30,
  });

  final AgendaEvent event;

  /// Categoria do previsto; ignorada nos eventos de fatura.
  final CategoryOption? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (event) {
      StatementDueEvent(:final card) => (
        colorFromHex(card.colorHex),
        LucideIcons.creditCard,
      ),
      StatementClosingEvent(:final card) => (
        colorFromHex(card.colorHex),
        LucideIcons.lock,
      ),
      DebtInstallmentEvent(:final debt) => (
        debtColorOf(debt, context.colors),
        debt.type == DebtType.financing ? LucideIcons.car : LucideIcons.receipt,
      ),
      PolicyRenewalEvent(:final policy) => (
        policyColorOf(context.colors),
        insuranceIconOf(policy.type),
      ),
      ExpectedTransactionEvent() => (null, null),
    };
    if (color == null || icon == null) {
      return CategoryBubble(category: category, size: size);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(icon, size: size * 0.53, color: color),
    );
  }
}

/// Um evento como linha de lista, com os textos de [AgendaEventTexts].
/// Com [describesWhen], o detalhe diz quando ("em 3 dias") em vez do tipo
/// do evento; [leading] troca o ícone (ex.: a data, na tela Início).
class AgendaEventItem extends StatelessWidget {
  const AgendaEventItem({
    super.key,
    required this.event,
    required this.today,
    required this.labels,
    required this.onTap,
    this.leading,
    this.describesWhen = false,
  });

  final AgendaEvent event;
  final DateTime today;
  final AgendaLabels labels;
  final VoidCallback onTap;
  final Widget? leading;
  final bool describesWhen;

  @override
  Widget build(BuildContext context) {
    final expected = switch (event) {
      ExpectedTransactionEvent(:final expected) => expected,
      _ => null,
    };
    final meansLabel = expected == null
        ? null
        : labels.means[expected.means.id];
    final subtitle = [
      describesWhen
          ? AgendaEventTexts.whenFrom(event.date, today)
          : AgendaEventTexts.kind(event),
      ?AgendaEventTexts.note(event, meansLabel: meansLabel),
    ].join(' · ');
    return AgendaEventRow(
      leading:
          leading ??
          AgendaEventBubble(
            event: event,
            category: labels.categories[expected?.categoryId],
          ),
      title: AgendaEventTexts.title(event),
      subtitle: subtitle,
      semanticsLabel: AgendaEventTexts.describe(
        event,
        today: today,
        meansLabel: meansLabel,
      ),
      amount: event.amount,
      isAlert: switch (event) {
        StatementDueEvent(:final isOverdue) => isOverdue,
        _ => false,
      },
      onTap: onTap,
    );
  }
}
