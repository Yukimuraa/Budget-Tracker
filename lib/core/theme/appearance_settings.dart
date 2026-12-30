import 'package:flutter/material.dart';

/// Supported theme modes for per-profile appearance personalization.
enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark'),
  amoled('amoled');

  const AppThemeMode(this.storageValue);
  final String storageValue;

  ThemeMode toFlutterThemeMode() => switch (this) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark || AppThemeMode.amoled => ThemeMode.dark,
      };

  static AppThemeMode fromFlutterThemeMode(ThemeMode mode) => switch (mode) {
        ThemeMode.system => AppThemeMode.system,
        ThemeMode.light => AppThemeMode.light,
        ThemeMode.dark => AppThemeMode.dark,
      };

  static AppThemeMode fromStorage(String? raw) {
    return AppThemeMode.values.firstWhere(
      (m) => m.storageValue == raw,
      orElse: () => AppThemeMode.light,
    );
  }
}

/// Controls how the Safe to Spend hero card chooses its surface color.
enum SafeToSpendColorMode {
  followAppColor('follow_app_color'),
  originalLime('original_lime'),
  custom('custom');

  const SafeToSpendColorMode(this.storageValue);
  final String storageValue;

  static SafeToSpendColorMode fromStorage(String? raw) {
    return SafeToSpendColorMode.values.firstWhere(
      (m) => m.storageValue == raw,
      orElse: () => SafeToSpendColorMode.followAppColor,
    );
  }
}

/// Named accent-color convenience preset.
@immutable
class AccentColorPreset {
  const AccentColorPreset({
    required this.name,
    required this.hex,
  });

  final String name;
  final String hex;
}

/// HEX validation, parsing, and accessible contrast utilities.
abstract final class AppColorUtils {
  static const String defaultLimeHex = '#D9F24B';
  static const Color defaultLimeColor = Color(0xFFD9F24B);
  static const Color darkInk = Color(0xFF151711);
  static const Color lightInk = Color(0xFFF8F7F2);

  static const List<AccentColorPreset> presetAccents = [
    AccentColorPreset(name: 'Lime', hex: '#D9F24B'),
    AccentColorPreset(name: 'Amber', hex: '#F59E0B'),
    AccentColorPreset(name: 'Orange', hex: '#F97316'),
    AccentColorPreset(name: 'Coral', hex: '#F06464'),
    AccentColorPreset(name: 'Rose', hex: '#E85D8F'),
    AccentColorPreset(name: 'Pink', hex: '#EC4899'),
    AccentColorPreset(name: 'Purple', hex: '#9B72CF'),
    AccentColorPreset(name: 'Violet', hex: '#7657D5'),
    AccentColorPreset(name: 'Blue', hex: '#3987E8'),
    AccentColorPreset(name: 'Sky Blue', hex: '#38A9D6'),
    AccentColorPreset(name: 'Cyan', hex: '#16B8B8'),
    AccentColorPreset(name: 'Teal', hex: '#159C91'),
    AccentColorPreset(name: 'Green', hex: '#299D68'),
    AccentColorPreset(name: 'Lime Green', hex: '#84B547'),
    AccentColorPreset(name: 'Brown', hex: '#A87958'),
    AccentColorPreset(name: 'Slate', hex: '#64748B'),
    AccentColorPreset(name: 'Indigo', hex: '#5265C5'),
  ];

  static final List<String> presetAccentHexes =
      presetAccents.map((p) => p.hex).toList(growable: false);

  static final RegExp _hexPattern = RegExp(r'^#?[0-9A-Fa-f]{6}$');

  static bool isValidHex(String? raw) {
    if (raw == null) return false;
    return _hexPattern.hasMatch(raw.trim());
  }

  /// Normalizes a 6-digit hex string to uppercase `#RRGGBB`, or returns [fallback].
  static String normalizeHex(
    String? raw, {
    String fallback = defaultLimeHex,
  }) {
    final trimmed = raw?.trim() ?? '';
    if (!_hexPattern.hasMatch(trimmed)) {
      return fallback;
    }
    final digits = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
    return '#${digits.toUpperCase()}';
  }

  static Color fromHex(
    String? raw, {
    Color fallback = defaultLimeColor,
  }) {
    final trimmed = raw?.trim() ?? '';
    if (!_hexPattern.hasMatch(trimmed)) {
      return fallback;
    }
    final digits = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
    final value = int.parse(digits, radix: 16);
    return Color(0xFF000000 | value);
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    final rgb = (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
  }

  /// Computes an accessible foreground ink color ([darkInk] or [lightInk])
  /// for any arbitrary [background] color using relative luminance.
  static Color accessibleForegroundFor(Color background) {
    return background.computeLuminance() > 0.38 ? darkInk : lightInk;
  }

  /// Derives a restrained soft tint for badges/indicators from [accent].
  static Color softTintFor(
    Color accent,
    Brightness brightness, {
    Color? baseColor,
  }) {
    final base = baseColor ??
        (brightness == Brightness.light
            ? lightInk
            : const Color(0xFF171B18));
    final alpha = brightness == Brightness.light ? 0.18 : 0.24;
    return Color.alphaBlend(accent.withValues(alpha: alpha), base);
  }
}

/// Centralized per-profile appearance configuration.
@immutable
class AppearanceSettings {
  AppearanceSettings({
    this.themeMode = AppThemeMode.light,
    String accentColorHex = AppColorUtils.defaultLimeHex,
    this.safeToSpendColorMode = SafeToSpendColorMode.followAppColor,
    String? customSafeToSpendColorHex,
  })  : accentColorHex = AppColorUtils.normalizeHex(accentColorHex),
        customSafeToSpendColorHex = customSafeToSpendColorHex != null &&
                AppColorUtils.isValidHex(customSafeToSpendColorHex)
            ? AppColorUtils.normalizeHex(customSafeToSpendColorHex)
            : null;

  final AppThemeMode themeMode;
  final String accentColorHex;
  final SafeToSpendColorMode safeToSpendColorMode;
  final String? customSafeToSpendColorHex;

  bool get isDefaultAccent =>
      accentColorHex == AppColorUtils.defaultLimeHex;

  Color get accentColor => AppColorUtils.fromHex(accentColorHex);

  Color get onAccentColor => AppColorUtils.accessibleForegroundFor(accentColor);

  Color get resolvedSafeToSpendColor {
    return switch (safeToSpendColorMode) {
      SafeToSpendColorMode.followAppColor => accentColor,
      SafeToSpendColorMode.originalLime => AppColorUtils.defaultLimeColor,
      SafeToSpendColorMode.custom => AppColorUtils.fromHex(
          customSafeToSpendColorHex,
          fallback: AppColorUtils.defaultLimeColor,
        ),
    };
  }

  Color get onSafeToSpendColor =>
      AppColorUtils.accessibleForegroundFor(resolvedSafeToSpendColor);

  AppearanceSettings copyWith({
    AppThemeMode? themeMode,
    String? accentColorHex,
    SafeToSpendColorMode? safeToSpendColorMode,
    String? customSafeToSpendColorHex,
    bool clearCustomSafeToSpendColor = false,
  }) {
    return AppearanceSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      safeToSpendColorMode: safeToSpendColorMode ?? this.safeToSpendColorMode,
      customSafeToSpendColorHex: clearCustomSafeToSpendColor
          ? null
          : (customSafeToSpendColorHex ?? this.customSafeToSpendColorHex),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppearanceSettings &&
        other.themeMode == themeMode &&
        other.accentColorHex == accentColorHex &&
        other.safeToSpendColorMode == safeToSpendColorMode &&
        other.customSafeToSpendColorHex == customSafeToSpendColorHex;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        accentColorHex,
        safeToSpendColorMode,
        customSafeToSpendColorHex,
      );
}
