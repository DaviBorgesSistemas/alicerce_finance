import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../ui/notice_banner.dart';
import '../../payment_means_option.dart';
import '../../widgets/payment_means_field.dart';

/// Primeiro passo: para onde vão os lançamentos e qual arquivo ler.
class ImportChooseStep extends StatelessWidget {
  const ImportChooseStep({
    super.key,
    required this.options,
    required this.means,
    required this.errorMessage,
    required this.onMeansChanged,
    required this.onPickFile,
    required this.onOpenAccounts,
  });

  final List<PaymentMeansOption> options;
  final PaymentMeans? means;
  final String? errorMessage;
  final ValueChanged<PaymentMeans?> onMeansChanged;
  final VoidCallback onPickFile;

  /// Abre "Contas e cartões", para cadastrar o cartão de um extrato.
  final VoidCallback onOpenAccounts;

  bool get _isMeansMissing => options.isNotEmpty && means == null;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final errorMessage = this.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Text(
          'Baixe o extrato no site ou no app do banco, em CSV ou OFX '
          '(até 10 MB), e escolha o arquivo aqui. Também vale a planilha '
          'Financeiro (.xlsx), com as abas "Geral" e "Lançamentos - mês". '
          'O que já foi importado não se repete.',
          style: AppTypography.body().copyWith(color: colors.ink2),
        ),
        if (options.isEmpty)
          _NoMeansYet(onOpenAccounts: onOpenAccounts)
        else
          PaymentMeansField(
            label: 'Importar para',
            options: options,
            selected: means,
            onChanged: onMeansChanged,
            helperText:
                'A conta ou o cartão do extrato. Na planilha, recebe os '
                'lançamentos que não dizem a conta.',
          ),
        if (errorMessage != null)
          NoticeBanner(
            icon: LucideIcons.circleAlert,
            isError: true,
            message: errorMessage,
          ),
        FilledButton.icon(
          onPressed: _isMeansMissing ? null : onPickFile,
          icon: const Icon(LucideIcons.upload, size: 18),
          label: const Text('Escolher arquivo'),
        ),
        if (_isMeansMissing)
          Text(
            'Escolha primeiro a conta ou o cartão.',
            textAlign: TextAlign.center,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}

/// Sem conta nem cartão cadastrado: o que acontece depois de escolher o
/// arquivo.
class _NoMeansYet extends StatelessWidget {
  const _NoMeansYet({required this.onOpenAccounts});

  final VoidCallback onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        const NoticeBanner(
          icon: LucideIcons.wallet,
          message:
              'Você ainda não tem contas. O Alicerce mostra as que encontrar '
              'no arquivo, para você conferir e cadastrar.',
        ),
        TextButton(
          onPressed: onOpenAccounts,
          child: const Text('É de um cartão? Cadastre o cartão'),
        ),
      ],
    );
  }
}
