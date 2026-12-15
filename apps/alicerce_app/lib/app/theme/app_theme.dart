import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_typography.dart';

/// Tema único do app, montado a partir dos tokens do protótipo.
ThemeData buildAppTheme() {
  const colors = AppColors.light;
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: AppFonts.text,
    scaffoldBackgroundColor: colors.background,
    extensions: const [colors],
    colorScheme: ColorScheme.light(
      primary: colors.forest2,
      onPrimary: Colors.white,
      secondary: colors.lime,
      onSecondary: colors.forest,
      surface: colors.surface,
      onSurface: colors.ink,
      onSurfaceVariant: colors.muted,
      outline: colors.line2,
      outlineVariant: colors.line,
      error: colors.negative,
      onError: Colors.white,
    ),
    textTheme: TextTheme(
      bodyMedium: AppTypography.body().copyWith(color: colors.ink),
      bodySmall: AppTypography.small().copyWith(color: colors.muted),
      titleLarge: AppTypography.pageTitle().copyWith(color: colors.ink),
      titleMedium: AppTypography.cardTitle().copyWith(color: colors.ink),
      labelLarge: AppTypography.body(weight: FontWeight.w700),
    ),
    dividerTheme: DividerThemeData(color: colors.line, thickness: 1, space: 1),
    focusColor: colors.forest3.withValues(alpha: 0.12),
    hoverColor: colors.surface3,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.forest2,
        foregroundColor: Colors.white,
        disabledBackgroundColor: colors.line2,
        minimumSize: const Size(0, AppSizes.minimumTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: controlShape,
        textStyle: AppTypography.body(weight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.ink,
        side: BorderSide(color: colors.line2),
        minimumSize: const Size(0, AppSizes.minimumTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: controlShape,
        textStyle: AppTypography.body(weight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.forest2,
        minimumSize: const Size(0, AppSizes.minimumTapTarget),
        shape: controlShape,
        textStyle: AppTypography.body(weight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: AppTypography.body(
        weight: FontWeight.w600,
      ).copyWith(color: colors.ink2),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintStyle: AppTypography.body().copyWith(color: colors.faint),
      helperStyle: AppTypography.small().copyWith(color: colors.muted),
      errorStyle: AppTypography.small().copyWith(color: colors.negative),
      border: _inputBorder(colors.line2),
      enabledBorder: _inputBorder(colors.line2),
      focusedBorder: _inputBorder(colors.forest3, width: 1.6),
      errorBorder: _inputBorder(colors.negative),
      focusedErrorBorder: _inputBorder(colors.negative, width: 1.6),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: AppTypography.small(
        weight: FontWeight.w600,
      ).copyWith(color: Colors.white),
      waitDuration: const Duration(milliseconds: 400),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.ink,
      behavior: SnackBarBehavior.floating,
      shape: controlShape,
      contentTextStyle: AppTypography.body(
        weight: FontWeight.w600,
      ).copyWith(color: Colors.white),
    ),
  );
}

OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      borderSide: BorderSide(color: color, width: width),
    );
