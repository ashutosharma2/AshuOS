import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Turns the design tokens into the theme the standard widgets read.
abstract final class AppTheme {
  static const _scheme = ColorScheme.dark(
    surface: AppColors.surfacePrimary,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    primary: AppColors.accent,
    onPrimary: AppColors.accentForeground,
    primaryContainer: AppColors.accentBackground,
    onPrimaryContainer: AppColors.textPrimary,
    secondary: AppColors.accentMuted,
    onSecondary: AppColors.textPrimary,
    error: AppColors.danger,
    onError: AppColors.accentForeground,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
  );

  static ThemeData get dark {
    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: AppRadii.button,
          borderSide: BorderSide(color: color, width: width),
        );

    const buttonShape = RoundedRectangleBorder(borderRadius: AppRadii.button);
    const buttonSize = Size(AppSizes.touchTarget, AppSizes.touchTarget);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.standard);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: _scheme,
      fontFamily: AppText.family,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.border,
      splashFactory: NoSplash.splashFactory,
      hoverColor: AppColors.surfaceHover,
      focusColor: AppColors.surfaceHover,
      highlightColor: AppColors.surfaceElevated,
      textTheme: const TextTheme(
        displaySmall: AppText.hero,
        headlineMedium: AppText.pageTitle,
        titleLarge: AppText.sectionTitle,
        titleMedium: AppText.cardTitle,
        bodyLarge: AppText.body,
        bodyMedium: AppText.body,
        bodySmall: AppText.secondary,
        labelLarge: AppText.label,
        labelSmall: AppText.metadata,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentForeground,
          disabledBackgroundColor: AppColors.surfaceElevated,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textMuted,
          side: const BorderSide(color: AppColors.border),
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: AppText.label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
          shape: buttonShape,
          textStyle: AppText.label,
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.textSecondary, size: 20),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surfaceSecondary,
        hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
        helperStyle: AppText.metadata,
        errorStyle: AppText.metadata.copyWith(color: AppColors.danger),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.small,
        ),
        enabledBorder: fieldBorder(AppColors.borderStrong),
        focusedBorder: fieldBorder(AppColors.accent, 2),
        errorBorder: fieldBorder(AppColors.danger),
        focusedErrorBorder: fieldBorder(AppColors.danger, 2),
        disabledBorder: fieldBorder(AppColors.border),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.largeCard,
          side: BorderSide(color: AppColors.border),
        ),
        titleTextStyle: AppText.sectionTitle,
        contentTextStyle: AppText.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: AppColors.borderStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceHover,
        contentTextStyle: AppText.body,
        actionTextColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.button),
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.largeCard,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceHover,
          borderRadius: AppRadii.control,
        ),
        textStyle: AppText.secondary,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.surfaceHover,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.sectionTitle,
      ),
    );
  }
}
