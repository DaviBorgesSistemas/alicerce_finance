import 'package:alicerce_core/alicerce_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/session/repositories.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../ui/form_actions.dart';
import '../../../ui/format/formatters.dart';
import '../../../ui/money_field.dart';
import '../../../ui/side_panel.dart';
import '../need_block.dart';

/// Abre o painel que configura um bloco da cobertura necessária de um
/// titular. Em Sucessão, o campo já vem com [suggestedSuccession] quando
/// ainda não há valor salvo (PRO-03).
Future<void> showNeedForm(
  BuildContext context, {
  required NeedBlock block,
  required String holderName,
  required ProtectionNeed need,
  required Money suggestedSuccession,
}) => showSidePanel<void>(
  context,
  title: '${block.title} · $holderName',
  width: 440,
  body: _NeedForm(
    block: block,
    need: need,
    suggestedSuccession: suggestedSuccession,
  ),
);

class _NeedForm extends ConsumerStatefulWidget {
  const _NeedForm({
    required this.block,
    required this.need,
    required this.suggestedSuccession,
  });

  final NeedBlock block;
  final ProtectionNeed need;
  final Money suggestedSuccession;

  @override
  ConsumerState<_NeedForm> createState() => _NeedFormState();
}

class _NeedFormState extends ConsumerState<_NeedForm> {
  late final _years = TextEditingController(
    text: widget.need.lifestyleYears == 0
        ? ''
        : widget.need.lifestyleYears.toString(),
  );
  late Money? _education = widget.need.education;
  late Money? _lifestyleMonthly = widget.need.lifestyleMonthly;
  late Money? _succession = _initialSuccession;
  Map<ProtectionNeedField, String> _problems = const {};
  String? _saveError;
  bool _isSaving = false;

  /// O valor salvo; sem ele, a sugestão de sucessão.
  Money get _initialSuccession => widget.need.succession.isPositive
      ? widget.need.succession
      : widget.suggestedSuccession;

  bool get _isShowingSuggestion =>
      !widget.need.succession.isPositive &&
      widget.suggestedSuccession.isPositive;

  @override
  void dispose() {
    _years.dispose();
    super.dispose();
  }

  ProtectionNeed _need() => switch (widget.block) {
    NeedBlock.education => widget.need.copyWith(
      education: _education ?? Money.zero,
    ),
    NeedBlock.lifestyle => widget.need.copyWith(
      lifestyleMonthly: _lifestyleMonthly ?? Money.zero,
      lifestyleYears: int.tryParse(_years.text.trim()) ?? 0,
    ),
    NeedBlock.succession => widget.need.copyWith(
      succession: _succession ?? Money.zero,
    ),
  };

  Future<void> _submit() async {
    final need = _need();
    setState(() {
      _problems = need.problems();
      _saveError = null;
    });
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(protectionNeedRepositoryProvider).save(need);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Não foi possível salvar a cobertura. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        ...switch (widget.block) {
          NeedBlock.education => _educationFields(),
          NeedBlock.lifestyle => _lifestyleFields(),
          NeedBlock.succession => _successionFields(),
        },
        FormActions(
          saveLabel: 'Salvar cobertura',
          isSaving: _isSaving,
          errorMessage: _saveError,
          onSave: _submit,
        ),
      ],
    );
  }

  List<Widget> _educationFields() => [
    MoneyField(
      label: 'Valor para custear a educação dos dependentes',
      initialValue: _education,
      autofocus: true,
      enabled: !_isSaving,
      errorText: _problems[ProtectionNeedField.education],
      onChanged: (value) => _education = value,
      onSubmitted: _submit,
    ),
    const _Hint('Ex.: mensalidade × meses restantes até a formatura.'),
  ];

  List<Widget> _lifestyleFields() {
    final preview = widget.need
        .copyWith(
          lifestyleMonthly: _lifestyleMonthly ?? Money.zero,
          lifestyleYears: int.tryParse(_years.text.trim()) ?? 0,
        )
        .lifestyle;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            child: MoneyField(
              label: 'Renda mensal a repor',
              initialValue: _lifestyleMonthly,
              autofocus: true,
              enabled: !_isSaving,
              errorText: _problems[ProtectionNeedField.lifestyleMonthly],
              onChanged: (value) => setState(() => _lifestyleMonthly = value),
            ),
          ),
          Expanded(
            child: TextFormField(
              controller: _years,
              enabled: !_isSaving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Por quantos anos',
                errorText: _problems[ProtectionNeedField.lifestyleYears],
              ),
            ),
          ),
        ],
      ),
      _Hint(
        'Cobertura para o padrão de vida: ${Formatters.money(preview)} '
        '(renda mensal × 12 × anos).',
      ),
    ];
  }

  List<Widget> _successionFields() => [
    MoneyField(
      label: 'Custos de sucessão',
      initialValue: _succession,
      autofocus: true,
      enabled: !_isSaving,
      errorText: _problems[ProtectionNeedField.succession],
      onChanged: (value) => _succession = value,
      onSubmitted: _submit,
    ),
    _Hint(
      widget.suggestedSuccession.isPositive
          ? 'Sugestão: cerca de 15% da parte do patrimônio de cada titular '
                '(${Formatters.money(widget.suggestedSuccession)})'
                '${_isShowingSuggestion ? ', já preenchida' : ''}.'
          : 'Costuma ser cerca de 15% da parte do patrimônio de cada titular '
                '(ITCMD, inventário e honorários). Cadastre bens e '
                'investimentos para ver a sugestão.',
    ),
  ];
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.small().copyWith(color: context.colors.muted),
  );
}
