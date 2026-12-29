import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'appearance_settings.dart';

abstract final class AppTheme {
  static ThemeData light({AppearanceSettings? appearance}) {
    final colors = _applyAccent(AppColors.light, Brightness.light, appearance);
    return _build(Brightness.light, colors);
  }

  static ThemeData dark({AppearanceSettings? appearance}) {
    final base = appearance?.themeMode == AppThemeMode.amoled
        ? AppColors.amoled
        : AppColors.dark;
    final colors = _applyAccent(base, Brightness.dark, appearance);
    return _build(Brightness.dark, colors);
  }

  static AppColors _applyAccent(
    AppColors base,
    Brightness brightness,
    AppearanceSettings? appearance,
  ) {
    if (appearance == null || appearance.isDefaultAccent) {
      return base;
    }
    final accent = appearance.accentColor;
    return base.withCustomAccent(
      accent: accent,
      onAccent: AppColorUtils.accessibleForegroundFor(accent),
      accentSoft: AppColorUtils.softTintFor(
        accent,
        brightness,
        baseColor: base.background,
      ),
    );
  }

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final isLight = brightness == Brightness.light;
    final textTheme = AppTypography.textTheme(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primaryAccent,
        onPrimary: colors.onPrimaryAccent,
        secondary: colors.secondaryAccent,
        onSecondary: colors.onPrimaryAccent,
        error: colors.negative,
        onError: colors.onPrimaryAccent,
        surface: colors.surface,
        onSurface: colors.primaryText,
        outline: colors.border,
        surfaceContainerHighest: colors.secondarySurface,
      ),
      extensions: [colors],
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle:
            isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: colors.border, width: AppSizes.borderWidth),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: AppSizes.borderWidth,
        space: 1,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
          foregroundColor: colors.primaryAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium,
        labelStyle: textTheme.labelMedium,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colors.border, width: AppSizes.borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colors.border, width: AppSizes.borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colors.primaryAccent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colors.negative, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: colors.negative, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.primaryText,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: colors.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: colors.border, width: AppSizes.borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.card),
          ),
        ),
      ),
    );
  }
}
