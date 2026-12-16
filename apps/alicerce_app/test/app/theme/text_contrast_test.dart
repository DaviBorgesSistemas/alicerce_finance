import 'package:alicerce_app/app/theme/app_colors.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contraste mínimo AA para texto comum (WCAG 2.1).
const _minimumTextContrast = 4.5;

void main() {
  const colors = AppColors.light;
  final backgrounds = {
    'fundo': colors.background,
    'superfície': colors.surface,
    'superfície 2': colors.surface2,
    'superfície 3': colors.surface3,
  };
  final textColors = {
    'ink': colors.ink,
    'ink2': colors.ink2,
    'muted': colors.muted,
  };

  for (final MapEntry(key: textName, value: text) in textColors.entries) {
    for (final MapEntry(key: backgroundName, value: background)
        in backgrounds.entries) {
      test('o texto $textName passa em AA sobre $backgroundName', () {
        expect(
          _contrastRatio(text, background),
          greaterThanOrEqualTo(_minimumTextContrast),
        );
      });
    }
  }
}

double _contrastRatio(Color a, Color b) {
  final lighter = a.computeLuminance() > b.computeLuminance() ? a : b;
  final darker = identical(lighter, a) ? b : a;
  return (lighter.computeLuminance() + 0.05) /
      (darker.computeLuminance() + 0.05);
}
