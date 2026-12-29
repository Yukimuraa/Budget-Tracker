import 'package:flutter/material.dart';

import '../core/database/repositories/budget_tracker_repository.dart';
import '../core/theme/appearance_settings.dart';
import '../core/utils/currency_formatter.dart';

/// Shared preferences, appearance configuration, and active profile state
/// synchronized with Drift.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({
    ThemeMode initialThemeMode = ThemeMode.light,
    AppearanceSettings? initialAppearance,
    bool initialHideAmounts = false,
    AppCurrency initialDefaultCurrency = AppCurrency.php,
  })  : _appearance = initialAppearance ??
            AppearanceSettings(
              themeMode: AppThemeMode.fromFlutterThemeMode(initialThemeMode),
            ),
        _hideAmounts = initialHideAmounts,
        _defaultCurrency = initialDefaultCurrency;

  BudgetTrackerRepository? _repository;
  int? _activeUserId;

  AppearanceSettings _appearance;
  bool _hideAmounts;
  AppCurrency _defaultCurrency;
  bool _notificationsEnabled = true;
  String _displayName = 'Alex Rivera';
  String _email = 'alex.rivera@example.com';

  AppearanceSettings get appearance => _appearance;
  AppThemeMode get appThemeMode => _appearance.themeMode;
  ThemeMode get themeMode => _appearance.themeMode.toFlutterThemeMode();
  bool get hideAmounts => _hideAmounts;
  AppCurrency get defaultCurrency => _defaultCurrency;
  bool get notificationsEnabled => _notificationsEnabled;
  String get displayName => _displayName;
  String get email => _email;

  void attachPersistence({
    required BudgetTrackerRepository repository,
    required int? userId,
  }) {
    _repository = repository;
    _activeUserId = userId;
  }

  void hydrateFromUser({
    required String displayName,
    required String email,
    required AppCurrency defaultCurrency,
    required String themeModeName,
    String accentColorHex = AppColorUtils.defaultLimeHex,
    String safeToSpendColorMode = 'follow_app_color',
    String? customSafeToSpendColorHex,
    required bool hideAmounts,
    required bool notificationsEnabled,
  }) {
    _displayName = displayName;
    _email = email;
    _defaultCurrency = defaultCurrency;
    _appearance = AppearanceSettings(
      themeMode: AppThemeMode.fromStorage(themeModeName),
      accentColorHex: accentColorHex,
      safeToSpendColorMode:
          SafeToSpendColorMode.fromStorage(safeToSpendColorMode),
      customSafeToSpendColorHex: customSafeToSpendColorHex,
    );
    _hideAmounts = hideAmounts;
    _notificationsEnabled = notificationsEnabled;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    setAppThemeMode(AppThemeMode.fromFlutterThemeMode(mode));
  }

  void setAppThemeMode(AppThemeMode mode) {
    if (_appearance.themeMode == mode) return;
    _appearance = _appearance.copyWith(themeMode: mode);
    notifyListeners();
    _persistPreferences(themeMode: mode.storageValue);
  }

  void setAccentColorHex(String hex) {
    final normalized = AppColorUtils.normalizeHex(hex);
    if (_appearance.accentColorHex == normalized) return;
    _appearance = _appearance.copyWith(accentColorHex: normalized);
    notifyListeners();
    _persistPreferences(accentColorHex: normalized);
  }

  void setSafeToSpendColorMode(SafeToSpendColorMode mode) {
    if (_appearance.safeToSpendColorMode == mode) return;
    _appearance = _appearance.copyWith(safeToSpendColorMode: mode);
    notifyListeners();
    _persistPreferences(safeToSpendColorMode: mode.storageValue);
  }

  void setCustomSafeToSpendColorHex(String? hex) {
    if (hex == null) {
      if (_appearance.customSafeToSpendColorHex == null) return;
      _appearance = _appearance.copyWith(clearCustomSafeToSpendColor: true);
      notifyListeners();
      _persistPreferences(clearCustomSafeToSpendColor: true);
      return;
    }
    if (!AppColorUtils.isValidHex(hex)) return;
    final normalized = AppColorUtils.normalizeHex(hex);
    if (_appearance.customSafeToSpendColorHex == normalized) return;
    _appearance = _appearance.copyWith(customSafeToSpendColorHex: normalized);
    notifyListeners();
    _persistPreferences(customSafeToSpendColorHex: normalized);
  }

  void updateAppearance(AppearanceSettings next) {
    if (_appearance == next) return;
    _appearance = next;
    notifyListeners();
    _persistPreferences(
      themeMode: next.themeMode.storageValue,
      accentColorHex: next.accentColorHex,
      safeToSpendColorMode: next.safeToSpendColorMode.storageValue,
      customSafeToSpendColorHex: next.customSafeToSpendColorHex,
      clearCustomSafeToSpendColor: next.customSafeToSpendColorHex == null,
    );
  }

  void toggleLightDark() {
    final next = _appearance.themeMode == AppThemeMode.dark ||
            _appearance.themeMode == AppThemeMode.amoled
        ? AppThemeMode.light
        : AppThemeMode.dark;
    setAppThemeMode(next);
  }

  void setHideAmounts(bool value) {
    if (_hideAmounts == value) return;
    _hideAmounts = value;
    notifyListeners();
    _persistPreferences(hideAmounts: value);
  }

  void toggleHideAmounts() => setHideAmounts(!_hideAmounts);

  void setDefaultCurrency(AppCurrency currency) {
    if (_defaultCurrency == currency) return;
    _defaultCurrency = currency;
    notifyListeners();
    _persistPreferences(defaultCurrency: currency);
  }

  void setNotificationsEnabled(bool enabled) {
    if (_notificationsEnabled == enabled) return;
    _notificationsEnabled = enabled;
    notifyListeners();
    _persistPreferences(notificationsEnabled: enabled);
  }

  void updateProfile({
    required String displayName,
    required String email,
  }) {
    _displayName = displayName.trim();
    _email = email.trim().toLowerCase();
    notifyListeners();
    final repo = _repository;
    final uid = _activeUserId;
    if (repo != null && uid != null) {
      repo.updateUserProfile(
        userId: uid,
        displayName: _displayName,
        email: _email,
      );
    }
  }

  void _persistPreferences({
    AppCurrency? defaultCurrency,
    String? themeMode,
    String? accentColorHex,
    String? safeToSpendColorMode,
    String? customSafeToSpendColorHex,
    bool clearCustomSafeToSpendColor = false,
    bool? hideAmounts,
    bool? notificationsEnabled,
  }) {
    final repo = _repository;
    final uid = _activeUserId;
    if (repo == null || uid == null) return;
    repo.updateUserPreferences(
      userId: uid,
      defaultCurrency: defaultCurrency,
      themeMode: themeMode,
      accentColorHex: accentColorHex,
      safeToSpendColorMode: safeToSpendColorMode,
      customSafeToSpendColorHex: customSafeToSpendColorHex,
      clearCustomSafeToSpendColor: clearCustomSafeToSpendColor,
      hideAmounts: hideAmounts,
      notificationsEnabled: notificationsEnabled,
    );
  }
}
