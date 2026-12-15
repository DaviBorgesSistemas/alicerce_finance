import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app/theme/app_typography.dart';
import 'format/formatters.dart';

/// Campo de data: digite `13/12/2026` ou escolha no calendário. Entrega a
/// data ou `null` se o texto não for uma data válida.
class DateField extends StatefulWidget {
  const DateField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final DateTime? initialValue;
  final ValueChanged<DateTime?> onChanged;

  /// `Enter` no campo: em geral, salva o formulário.
  final VoidCallback? onSubmitted;
  final String? errorText;
  final bool enabled;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  late final _controller = TextEditingController(
    text: switch (widget.initialValue) {
      final date? => Formatters.date(date),
      null => '',
    },
  );

  /// O calendário vai de 10 anos antes a 10 anos depois de hoje: cobre
  /// extratos antigos e parcelas futuras.
  static const _calendarRangeYears = 10;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickOnCalendar() async {
    final today = DateTime.now();
    final current = Formatters.tryParseDate(_controller.text) ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(today.year - _calendarRangeYears),
      lastDate: DateTime(today.year + _calendarRangeYears, 12, 31),
    );
    if (picked == null) return;
    _controller.text = Formatters.date(picked);
    widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.datetime,
      style: AppTypography.number(size: 15),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d/]'))],
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: '13/12/2026',
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: 'Escolher no calendário',
          icon: const Icon(LucideIcons.calendar, size: 18),
          onPressed: widget.enabled ? _pickOnCalendar : null,
        ),
      ),
      onChanged: (text) => widget.onChanged(Formatters.tryParseDate(text)),
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    );
  }
}
