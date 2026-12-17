import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_sizes.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/hex_color.dart';
import '../agenda_month.dart';

/// Um dia do calendário (`.cal-cell` do protótipo): o número, as entradas e
/// saídas lançadas e um quadradinho por compromisso (na cor do cartão; os
/// previstos em cinza).
class CalendarDayCell extends StatefulWidget {
  const CalendarDayCell({
    super.key,
    required this.day,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    required this.onTap,
  });

  final AgendaDay day;

  /// Os eventos que o filtro deixa ver.
  final List<AgendaEvent> events;
  final bool isToday;
  final bool isSelected;
  final bool isPast;
  final VoidCallback onTap;

  static const minHeight = 84.0;
  static const _maxMarkers = 4;

  @override
  State<CalendarDayCell> createState() => _CalendarDayCellState();
}

class _CalendarDayCellState extends State<CalendarDayCell> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final totals = widget.day.totals;
    final borderColor = widget.isSelected || _isFocused
        ? colors.forest
        : colors.line;
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: _semanticsLabel(),
      excludeSemantics: true,
      child: Material(
        color: widget.isPast ? colors.surface2 : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          side: BorderSide(
            color: borderColor,
            width: widget.isSelected || _isFocused ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (isFocused) => setState(() => _isFocused = isFocused),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: CalendarDayCell.minHeight,
            ),
            decoration: widget.isToday
                ? BoxDecoration(
                    border: Border.all(color: colors.lime, width: 2),
                    borderRadius: BorderRadius.circular(
                      AppSizes.radiusSmall - 1,
                    ),
                  )
                : null,
            padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                _DayNumber(day: widget.day.date.day, isToday: widget.isToday),
                if (totals.income.isPositive)
                  _DayAmount(
                    text: '+${Formatters.amountRounded(totals.income)}',
                    color: colors.positive,
                  ),
                if (totals.expense.isPositive)
                  _DayAmount(
                    text: '−${Formatters.amountRounded(totals.expense)}',
                    color: colors.ink2,
                  ),
                if (widget.events.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  _EventMarkers(
                    events: widget.events,
                    maxMarkers: CalendarDayCell._maxMarkers,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Segunda-feira, 14 de dezembro, hoje. Entradas R$ 8.500,00. Saídas
  /// R$ 459,90. 2 compromissos."
  String _semanticsLabel() {
    final totals = widget.day.totals;
    return [
      [
        Formatters.weekdayAndDay(widget.day.date),
        if (widget.isToday) 'hoje',
      ].join(', '),
      if (totals.income.isPositive)
        'Entradas ${Formatters.money(totals.income)}',
      if (totals.expense.isPositive)
        'Saídas ${Formatters.money(totals.expense)}',
      if (widget.events.isNotEmpty)
        Formatters.count(widget.events.length, 'compromisso', 'compromissos'),
    ].join('. ');
  }
}

class _DayNumber extends StatelessWidget {
  const _DayNumber({required this.day, required this.isToday});

  final int day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppTypography.number(size: 13, weight: FontWeight.w600);
    if (!isToday) return Text('$day', style: style.copyWith(color: colors.ink));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colors.forest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('$day', style: style.copyWith(color: colors.surface)),
    );
  }
}

class _DayAmount extends StatelessWidget {
  const _DayAmount({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        style: AppTypography.number(size: 12).copyWith(color: color),
      ),
    );
  }
}

class _EventMarkers extends StatelessWidget {
  const _EventMarkers({required this.events, required this.maxMarkers});

  final List<AgendaEvent> events;
  final int maxMarkers;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hidden = events.length - maxMarkers;
    return Wrap(
      spacing: 3,
      runSpacing: 3,
      children: [
        for (final event in events.take(maxMarkers))
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: markerColorOf(
                event,
                colors: colors,
                expectedColor: colors.faint,
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        if (hidden > 0)
          Text(
            '+$hidden',
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}

/// A cor do quadradinho do evento: a do cartão nos vencimentos e
/// fechamentos, a do tipo de dívida nas parcelas ([debtColorOf]), azul nas
/// renovações de seguro ([policyColorOf]) e [expectedColor] nos previstos.
Color markerColorOf(
  AgendaEvent event, {
  required AppColors colors,
  required Color expectedColor,
}) => switch (event) {
  StatementDueEvent(:final card) ||
  StatementClosingEvent(:final card) => colorFromHex(card.colorHex),
  DebtInstallmentEvent(:final debt) => debtColorOf(debt, colors),
  PolicyRenewalEvent() => policyColorOf(colors),
  ExpectedTransactionEvent() => expectedColor,
};

/// Renovação de seguro em azul: a única cor de aviso sem dinheiro.
Color policyColorOf(AppColors colors) => colors.blue;

/// Financiamento em âmbar, empréstimo e outras dívidas em laranja.
Color debtColorOf(Debt debt, AppColors colors) => switch (debt.type) {
  DebtType.financing => colors.amber,
  DebtType.loan => colors.orange,
};
