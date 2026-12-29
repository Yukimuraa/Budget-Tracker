import 'package:flutter/material.dart';

/// Semantic color tokens for the Warm Minimalist design system.
///
/// Always access via `context.appColors` rather than hardcoding hex values
/// inside screens or widgets.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.secondarySurface,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
    required this.primaryAccent,
    required this.accentSoft,
    required this.secondaryAccent,
    required this.sand,
    required this.positive,
    required this.positiveSoft,
    required this.negative,
    required this.negativeSoft,
    required this.warning,
    required this.warningSoft,
    required this.neutral,
    required this.neutralSoft,
    required this.onPrimaryAccent,
  });

  final Color background;
  final Color surface;
  final Color secondarySurface;
  final Color primaryText;
  final Color secondaryText;
  final Color border;
  final Color primaryAccent;
  final Color accentSoft;
  final Color secondaryAccent;
  final Color sand;

  // Restrained financial status colors (never used as the sole indicator).
  final Color positive;
  final Color positiveSoft;
  final Color negative;
  final Color negativeSoft;
  final Color warning;
  final Color warningSoft;
  final Color neutral;
  final Color neutralSoft;
  final Color onPrimaryAccent;

  static const AppColors light = AppColors(
    background: Color(0xFFF8F7F2),
    surface: Color(0xFFFFFFFF),
    secondarySurface: Color(0xFFF0EFE8),
    primaryText: Color(0xFF292D29),
    secondaryText: Color(0xFF777D75),
    border: Color(0xFFE9E8DF),
    primaryAccent: Color(0xFF718675),
    accentSoft: Color(0xFFDCE7DC),
    secondaryAccent: Color(0xFFB98262),
    sand: Color(0xFFE9DCC8),
    positive: Color(0xFF3E6B48),
    positiveSoft: Color(0xFFE5EFE6),
    negative: Color(0xFFA84A44),
    negativeSoft: Color(0xFFF5E6E5),
    warning: Color(0xFF9E6B2B),
    warningSoft: Color(0xFFF6EFE2),
    neutral: Color(0xFF6E736C),
    neutralSoft: Color(0xFFECECE6),
    onPrimaryAccent: Color(0xFFFFFFFF),
  );

  static const AppColors dark = AppColors(
    background: Color(0xFF171B18),
    surface: Color(0xFF222923),
    secondarySurface: Color(0xFF29312B),
    primaryText: Color(0xFFF1F2EC),
    secondaryText: Color(0xFFA7AEA5),
    border: Color(0xFF343D36),
    primaryAccent: Color(0xFF9AB39C),
    accentSoft: Color(0xFF35463A),
    secondaryAccent: Color(0xFFD3A487),
    sand: Color(0xFF3A332A),
    positive: Color(0xFF84B88E),
    positiveSoft: Color(0xFF243728),
    negative: Color(0xFFD9827C),
    negativeSoft: Color(0xFF3B2625),
    warning: Color(0xFFD8A866),
    warningSoft: Color(0xFF3A3122),
    neutral: Color(0xFF9DA39B),
    neutralSoft: Color(0xFF2B312C),
    onPrimaryAccent: Color(0xFF171B18),
  );

  static const AppColors amoled = AppColors(
    background: Color(0xFF000000),
    surface: Color(0xFF0E110E),
    secondarySurface: Color(0xFF161B16),
    primaryText: Color(0xFFF1F2EC),
    secondaryText: Color(0xFFA7AEA5),
    border: Color(0xFF242B24),
    primaryAccent: Color(0xFF9AB39C),
    accentSoft: Color(0xFF223026),
    secondaryAccent: Color(0xFFD3A487),
    sand: Color(0xFF26211B),
    positive: Color(0xFF84B88E),
    positiveSoft: Color(0xFF18281B),
    negative: Color(0xFFD9827C),
    negativeSoft: Color(0xFF2E1B1A),
    warning: Color(0xFFD8A866),
    warningSoft: Color(0xFF2C2418),
    neutral: Color(0xFF9DA39B),
    neutralSoft: Color(0xFF1E231F),
    onPrimaryAccent: Color(0xFF000000),
  );

  /// Returns a copy of this palette with custom accent and accessible ink colors.
  AppColors withCustomAccent({
    required Color accent,
    required Color onAccent,
    required Color accentSoft,
  }) {
    return copyWith(
      primaryAccent: accent,
      onPrimaryAccent: onAccent,
      accentSoft: accentSoft,
    );
  }

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? secondarySurface,
    Color? primaryText,
    Color? secondaryText,
    Color? border,
    Color? primaryAccent,
    Color? accentSoft,
    Color? secondaryAccent,
    Color? sand,
    Color? positive,
    Color? positiveSoft,
    Color? negative,
    Color? negativeSoft,
    Color? warning,
    Color? warningSoft,
    Color? neutral,
    Color? neutralSoft,
    Color? onPrimaryAccent,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      border: border ?? this.border,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      sand: sand ?? this.sand,
      positive: positive ?? this.positive,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      negative: negative ?? this.negative,
      negativeSoft: negativeSoft ?? this.negativeSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      neutral: neutral ?? this.neutral,
      neutralSoft: neutralSoft ?? this.neutralSoft,
      onPrimaryAccent: onPrimaryAccent ?? this.onPrimaryAccent,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      secondarySurface: Color.lerp(secondarySurface, other.secondarySurface, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      sand: Color.lerp(sand, other.sand, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveSoft: Color.lerp(positiveSoft, other.positiveSoft, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      negativeSoft: Color.lerp(negativeSoft, other.negativeSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      neutralSoft: Color.lerp(neutralSoft, other.neutralSoft, t)!,
      onPrimaryAccent: Color.lerp(onPrimaryAccent, other.onPrimaryAccent, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
