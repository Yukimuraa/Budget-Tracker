import 'package:flutter/material.dart';

import '../core/utils/currency_formatter.dart';

/// Shared in-memory preferences and profile state for the Phase 0 prototype.
///
/// Centralizes theme mode, privacy masking, default currency, and mock profile
/// details so changes in Settings or any screen header stay synchronized.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController({
    ThemeMode initialThemeMode = ThemeMode.light,
    bool initialHideAmounts = false,
    AppCurrency initialDefaultCurrency = AppCurrency.php,
  })  : _themeMode = initialThemeMode,
        _hideAmounts = initialHideAmounts,
        _defaultCurrency = initialDefaultCurrency;

  ThemeMode _themeMode;
  bool _hideAmounts;
  AppCurrency _defaultCurrency;
  bool _notificationsEnabled = true;
  String _displayName = 'Alex Rivera';
  String _email = 'alex.rivera@example.com';

  ThemeMode get themeMode => _themeMode;
  bool get hideAmounts => _hideAmounts;
  AppCurrency get defaultCurrency => _defaultCurrency;
  bool get notificationsEnabled => _notificationsEnabled;
  String get displayName => _displayName;
  String get email => _email;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void toggleLightDark() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setHideAmounts(bool value) {
    if (_hideAmounts == value) return;
    _hideAmounts = value;
    notifyListeners();
  }

  void toggleHideAmounts() {
    _hideAmounts = !_hideAmounts;
    notifyListeners();
  }

  void setDefaultCurrency(AppCurrency currency) {
    if (_defaultCurrency == currency) return;
    _defaultCurrency = currency;
    notifyListeners();
  }

  void setNotificationsEnabled(bool enabled) {
    if (_notificationsEnabled == enabled) return;
    _notificationsEnabled = enabled;
    notifyListeners();
  }

  void updateProfile({
    required String displayName,
    required String email,
  }) {
    _displayName = displayName.trim();
    _email = email.trim();
    notifyListeners();
  }
}
