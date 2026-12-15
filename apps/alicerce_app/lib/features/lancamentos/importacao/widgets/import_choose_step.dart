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
  });

  final List<PaymentMeansOption> options;
  final PaymentMeans? means;
  final String? errorMessage;
  final ValueChanged<PaymentMeans?> onMeansChanged;
  final VoidCallback onPickFile;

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
        PaymentMeansField(
          label: 'Importar para',
          options: options,
          selected: means,
          onChanged: onMeansChanged,
          helperText: 'A conta ou o cartão a que o extrato se refere.',
        ),
        if (errorMessage != null)
          NoticeBanner(
            icon: LucideIcons.circleAlert,
            isError: true,
            message: errorMessage,
          ),
        FilledButton.icon(
          onPressed: means == null ? null : onPickFile,
          icon: const Icon(LucideIcons.upload, size: 18),
          label: const Text('Escolher arquivo'),
        ),
        if (means == null)
          Text(
            'Escolha primeiro a conta ou o cartão.',
            textAlign: TextAlign.center,
            style: AppTypography.small().copyWith(color: colors.muted),
          ),
      ],
    );
  }
}
