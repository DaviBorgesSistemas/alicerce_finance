import 'package:alicerce_core/alicerce_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

/// Barra de quatro segmentos com o nome da força da senha ("Forte").
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strength = PasswordPolicy.strengthOf(password);
    final filled = strength.index + 1;
    final color = switch (strength) {
      PasswordStrength.weak => colors.negative,
      PasswordStrength.fair => colors.warning,
      PasswordStrength.good => colors.forest3,
      PasswordStrength.strong => colors.positive,
    };

    return Semantics(
      label: 'Força da senha: ${strength.label}',
      excludeSemantics: true,
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Row(
              spacing: 4,
              children: [
                for (var segment = 0; segment < 4; segment++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 5,
                      decoration: BoxDecoration(
                        color: password.isNotEmpty && segment < filled
                            ? color
                            : colors.line,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              password.isEmpty ? '' : strength.label,
              textAlign: TextAlign.right,
              style: AppTypography.small(
                weight: FontWeight.w700,
              ).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
