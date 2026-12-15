import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_typography.dart';
import 'format/formatters.dart';

/// Campo para digitar um valor em reais no formato brasileiro
/// (`1.234,56`). Trabalha em centavos: entrega um [Money] ou `null`.
///
/// Ao sair do campo, o texto é reescrito no formato padrão. Com
/// [acceptsArithmetic], aceita também uma conta (`20*21`), trocada pelo
/// resultado ao sair do campo (ADR 0012).
class MoneyField extends StatefulWidget {
  const MoneyField({
    super.key,
    required this.label,
    this.initialValue,
    this.onChanged,
    this.onSubmitted,
    this.allowNegative = false,
    this.acceptsArithmetic = false,
    this.isRequired = true,
    this.autofocus = false,
    this.enabled = true,
    this.errorText,
  });

  final String label;
  final Money? initialValue;
  final ValueChanged<Money?>? onChanged;

  /// `Enter` no campo: em geral, salva o formulário.
  final VoidCallback? onSubmitted;

  /// Lançamentos aceitam negativo (saída); metas e saldos, não.
  final bool allowNegative;

  /// Aceita `+ - * /` e parênteses (campos do plano).
  final bool acceptsArithmetic;
  final bool isRequired;
  final bool autofocus;
  final bool enabled;

  /// Erro de uma regra do formulário (ex.: "Informe um valor maior que
  /// zero."). O erro de formato do próprio campo tem prioridade.
  final String? errorText;

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final _controller = TextEditingController(
    text: switch (widget.initialValue) {
      final value? => Formatters.amount(value),
      null => '',
    },
  );
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rewriteOnBlur);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _rewriteOnBlur() {
    if (_focusNode.hasFocus) return;
    final value = _parse(_controller.text);
    if (value != null) _controller.text = Formatters.amount(value);
  }

  Money? _parse(String text) => widget.acceptsArithmetic
      ? evaluateAmountExpression(text)
      : Money.tryParse(text);

  String? _validate(String? text) {
    final trimmed = text?.trim() ?? '';
    if (trimmed.isEmpty) return widget.isRequired ? 'Informe o valor.' : null;
    final value = _parse(trimmed);
    if (value == null) {
      return widget.acceptsArithmetic
          ? 'Use um valor (1.234,56) ou uma conta (20*21).'
          : 'Use o formato 1.234,56.';
    }
    if (value.isNegative && !widget.allowNegative) {
      return 'O valor não pode ser negativo.';
    }
    return null;
  }

  RegExp get _allowedCharacters {
    if (widget.acceptsArithmetic) return RegExp(r'[\d.,+\-*/() ]');
    return RegExp(widget.allowNegative ? r'[\d.,\-]' : r'[\d.,]');
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixText: r'R$ ',
        hintText: '0,00',
        errorText: widget.errorText,
      ),
      style: AppTypography.number(size: 15),
      textAlign: TextAlign.right,
      // O teclado numérico do celular não tem * nem /.
      keyboardType: widget.acceptsArithmetic
          ? TextInputType.text
          : TextInputType.numberWithOptions(
              decimal: true,
              signed: widget.allowNegative,
            ),
      inputFormatters: [FilteringTextInputFormatter.allow(_allowedCharacters)],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: _validate,
      onChanged: (text) => widget.onChanged?.call(_parse(text)),
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    );
  }
}
