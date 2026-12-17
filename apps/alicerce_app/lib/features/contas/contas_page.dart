import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_sizes.dart';
import 'widgets/accounts_section.dart';
import 'widgets/credit_cards_section.dart';
import '../../app/theme/screen_size.dart';

/// Contas e cartões: saldos informados das contas e, dos cartões, limite,
/// fechamento, vencimento e a conta que paga a fatura.
///
/// Em telas largas, contas e cartões ficam lado a lado; nas estreitas, uma
/// seção embaixo da outra.
class ContasPage extends StatelessWidget {
  const ContasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth - 2 * context.pagePadding >=
            AppSizes.twoColumnsMinWidth;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.pagePadding,
            4,
            context.pagePadding,
            48,
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.contentMaxWidth,
              ),
              child: isWide
                  ? const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSizes.gridGap,
                      children: [
                        Expanded(child: AccountsSection()),
                        Expanded(child: CreditCardsSection()),
                      ],
                    )
                  : const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 28,
                      children: [AccountsSection(), CreditCardsSection()],
                    ),
            ),
          ),
        );
      },
    );
  }
}
