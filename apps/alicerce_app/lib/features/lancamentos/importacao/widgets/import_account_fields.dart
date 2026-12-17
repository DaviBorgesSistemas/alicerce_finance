import 'package:alicerce_core/alicerce_core.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/money_field.dart';
import '../../../../ui/owner_field.dart';
import '../../../contas/account_type_label.dart';
import '../../payment_means_option.dart';
import '../../widgets/payment_means_label.dart';
import '../import_account_entry.dart';

/// Os campos de uma conta no formulário da importação.
class ImportAccountFields extends StatelessWidget {
  const ImportAccountFields({
    super.key,
    required this.entry,
    required this.options,
    required this.people,
    required this.enabled,
    required this.institutionProblem,
    required this.onChanged,
    required this.onRemove,
  });

  final ImportAccountEntry entry;

  /// Contas e cartões já cadastrados, que podem ser usados no lugar.
  final List<PaymentMeansOption> options;
  final List<Person> people;
  final bool enabled;
  final String? institutionProblem;

  /// Aplica a mudança em [entry] e redesenha o formulário.
  final void Function(VoidCallback change) onChanged;

  /// `null` nas contas que o arquivo cita, que não podem sair.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.label,
                  style: AppTypography.body(
                    weight: FontWeight.w700,
                  ).copyWith(color: colors.ink),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Tirar esta conta',
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: enabled ? onRemove : null,
                ),
            ],
          ),
          if (options.isNotEmpty)
            _ExistingMeansField(
              entry: entry,
              options: options,
              enabled: enabled,
              onChanged: onChanged,
            ),
          if (entry.existingMeans == null)
            _NewAccountFields(
              entry: entry,
              people: people,
              enabled: enabled,
              institutionProblem: institutionProblem,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}

/// "Criar conta nova" ou uma das já cadastradas.
class _ExistingMeansField extends StatelessWidget {
  const _ExistingMeansField({
    required this.entry,
    required this.options,
    required this.enabled,
    required this.onChanged,
  });

  final ImportAccountEntry entry;
  final List<PaymentMeansOption> options;
  final bool enabled;
  final void Function(VoidCallback change) onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<PaymentMeans?>(
      isExpanded: true,
      initialValue: entry.existingMeans,
      decoration: const InputDecoration(labelText: 'O que fazer'),
      items: [
        const DropdownMenuItem(child: Text('Criar conta nova')),
        for (final option in options)
          DropdownMenuItem(
            value: option.means,
            child: PaymentMeansLabel(option: option),
          ),
      ],
      onChanged: enabled
          ? (means) => onChanged(() => entry.existingMeans = means)
          : null,
    );
  }
}

class _NewAccountFields extends StatelessWidget {
  const _NewAccountFields({
    required this.entry,
    required this.people,
    required this.enabled,
    required this.institutionProblem,
    required this.onChanged,
  });

  final ImportAccountEntry entry;
  final List<Person> people;
  final bool enabled;
  final String? institutionProblem;
  final void Function(VoidCallback change) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 14,
      children: [
        _FieldPair(
          first: TextFormField(
            controller: entry.institution,
            enabled: enabled,
            onChanged: (_) => onChanged(() {}),
            decoration: InputDecoration(
              labelText: 'Banco ou instituição',
              hintText: 'Ex.: Banco Inter',
              errorText: institutionProblem,
            ),
          ),
          second: TextFormField(
            controller: entry.nickname,
            enabled: enabled,
            onChanged: (_) => onChanged(() {}),
            decoration: const InputDecoration(labelText: 'Apelido (opcional)'),
          ),
        ),
        _FieldPair(
          first: OwnerField(
            people: people,
            ownerPersonId: entry.ownerPersonId,
            noOwnerLabel: 'Conjunta',
            enabled: enabled,
            onChanged: (id) => onChanged(() => entry.ownerPersonId = id),
          ),
          second: DropdownButtonFormField<AccountType>(
            isExpanded: true,
            initialValue: entry.type,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: [
              for (final type in AccountType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: enabled
                ? (type) => onChanged(() => entry.type = type ?? entry.type)
                : null,
          ),
        ),
        MoneyField(
          label: 'Saldo atual',
          initialValue: entry.balance,
          allowNegative: true,
          enabled: enabled,
          onChanged: (value) => entry.balance = value,
        ),
      ],
    );
  }
}

class _FieldPair extends StatelessWidget {
  const _FieldPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(child: first),
        Expanded(child: second),
      ],
    );
  }
}
