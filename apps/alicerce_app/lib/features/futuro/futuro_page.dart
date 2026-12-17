import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_sizes.dart';
import 'widgets/projects_content.dart';
import 'widgets/projects_header.dart';
import 'widgets/retirement_section.dart';
import '../../app/theme/screen_size.dart';

/// Futuro: "estamos no caminho dos nossos planos?". Traz o simulador de
/// aposentadoria (independência financeira) e, abaixo, os projetos de vida.
class FuturoPage extends StatelessWidget {
  const FuturoPage({super.key});

  @override
  Widget build(BuildContext context) {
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
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RetirementSection(),
              ProjectsHeader(),
              ProjectsContent(),
            ],
          ),
        ),
      ),
    );
  }
}
