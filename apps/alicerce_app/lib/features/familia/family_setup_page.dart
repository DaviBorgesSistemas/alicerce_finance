import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/session/session.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../ui/notice_banner.dart';
import '../senha/widgets/auth_layout.dart';

/// Primeira execução, depois da senha: nome da família, titulares
/// (adultos) e dependentes. Ao concluir, cria as categorias padrão.
class FamilySetupPage extends ConsumerStatefulWidget {
  const FamilySetupPage({super.key});

  @override
  ConsumerState<FamilySetupPage> createState() => _FamilySetupPageState();
}

class _FamilySetupPageState extends ConsumerState<FamilySetupPage> {
  final _householdName = TextEditingController();
  final _holders = [TextEditingController()];
  final _dependents = <TextEditingController>[];
  List<String> _problems = const [];
  bool _isSaving = false;

  @override
  void dispose() {
    for (final controller in [_householdName, ..._holders, ..._dependents]) {
      controller.dispose();
    }
    super.dispose();
  }

  FamilyDraft _draft() => FamilyDraft(
    householdName: _householdName.text,
    holders: [for (final field in _holders) field.text],
    dependents: [for (final field in _dependents) field.text],
  );

  Future<void> _submit() async {
    final draft = _draft();
    setState(() => _problems = draft.problems());
    if (_problems.isNotEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(sessionProvider.notifier).createFamily(draft);
    } on Object {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _problems = ['Não foi possível salvar. Tente de novo.'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      width: 520,
      title: 'Quem é a família?',
      description:
          'Titulares são os adultos que cuidam das finanças. '
          'Dependentes aparecem em categorias, projetos e seguros.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _householdName,
            autofocus: true,
            enabled: !_isSaving,
            decoration: const InputDecoration(
              labelText: 'Nome da família',
              hintText: 'Ex.: Ana, Davi e Elisa',
            ),
          ),
          const SizedBox(height: 22),
          _PeopleList(
            title: 'Titulares',
            addLabel: 'Adicionar titular',
            hint: 'Nome do titular',
            controllers: _holders,
            minimumCount: 1,
            enabled: !_isSaving,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 18),
          _PeopleList(
            title: 'Dependentes',
            addLabel: 'Adicionar dependente',
            hint: 'Nome do dependente',
            controllers: _dependents,
            minimumCount: 0,
            enabled: !_isSaving,
            onChanged: () => setState(() {}),
          ),
          if (_problems.isNotEmpty) ...[
            const SizedBox(height: 18),
            NoticeBanner(
              icon: LucideIcons.circleAlert,
              isError: true,
              message: _problems.join('\n'),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(_isSaving ? 'Preparando…' : 'Começar'),
          ),
        ],
      ),
    );
  }
}

/// Lista editável de nomes, com botão para adicionar e para remover.
class _PeopleList extends StatelessWidget {
  const _PeopleList({
    required this.title,
    required this.addLabel,
    required this.hint,
    required this.controllers,
    required this.minimumCount,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String addLabel;
  final String hint;
  final List<TextEditingController> controllers;
  final int minimumCount;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          title,
          style: AppTypography.body(
            weight: FontWeight.w700,
          ).copyWith(color: colors.ink2),
        ),
        for (final (index, controller) in controllers.indexed)
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  decoration: InputDecoration(hintText: hint),
                ),
              ),
              if (controllers.length > minimumCount)
                IconButton(
                  tooltip: 'Remover',
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: enabled
                      ? () {
                          final removed = controllers.removeAt(index);
                          onChanged();
                          // Descarta só depois que o campo sair da tela.
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => removed.dispose(),
                          );
                        }
                      : null,
                ),
            ],
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: enabled
                ? () {
                    controllers.add(TextEditingController());
                    onChanged();
                  }
                : null,
            icon: const Icon(LucideIcons.userPlus, size: 17),
            label: Text(addLabel),
          ),
        ),
      ],
    );
  }
}
