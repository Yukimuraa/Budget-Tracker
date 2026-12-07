import 'package:flutter/material.dart';

import '../../../app/app_preferences.dart';

enum AuthFlowState {
  unauthenticated,
  emailVerification,
  onboarding,
  authenticated,
}

/// Mock authentication state manager for Phase 0.
///
/// Designed with clean method boundaries so Phase 1 can swap in
/// Laravel Sanctum token authentication without rewriting UI screens.
class AuthController extends ChangeNotifier {
  AuthController({
    AuthFlowState initialState = AuthFlowState.unauthenticated,
  }) : _state = initialState;

  AuthFlowState _state;
  String? _pendingEmail;
  String? _pendingName;
  bool _rememberMe = true;

  AuthFlowState get state => _state;
  String? get pendingEmail => _pendingEmail;
  String? get pendingName => _pendingName;
  bool get rememberMe => _rememberMe;

  void login({
    required String email,
    required String password,
    required bool rememberMe,
    required AppPreferencesController preferences,
  }) {
    _rememberMe = rememberMe;
    final cleanEmail = email.trim();
    final derivedName = _deriveNameFromEmail(cleanEmail);
    preferences.updateProfile(
      displayName: preferences.displayName.isNotEmpty
          ? preferences.displayName
          : derivedName,
      email: cleanEmail,
    );
    _pendingEmail = cleanEmail;
    _state = AuthFlowState.authenticated;
    notifyListeners();
  }

  void register({
    required String fullName,
    required String email,
    required String password,
    required AppPreferencesController preferences,
  }) {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim();
    _pendingName = cleanName;
    _pendingEmail = cleanEmail;
    preferences.updateProfile(
      displayName: cleanName,
      email: cleanEmail,
    );
    _state = AuthFlowState.emailVerification;
    notifyListeners();
  }

  void completeEmailVerification() {
    _state = AuthFlowState.onboarding;
    notifyListeners();
  }

  void completeOnboarding() {
    _state = AuthFlowState.authenticated;
    notifyListeners();
  }

  void logout() {
    _state = AuthFlowState.unauthenticated;
    notifyListeners();
  }

  String _deriveNameFromEmail(String email) {
    final local = email.split('@').first;
    if (local.isEmpty) return 'Budget User';
    return local[0].toUpperCase() + local.substring(1);
  }
}
