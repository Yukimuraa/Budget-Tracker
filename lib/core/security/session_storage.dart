import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for persisting the active local user session ID securely.
abstract interface class SessionStorage {
  Future<int?> readActiveUserId();
  Future<void> writeActiveUserId(int userId);
  Future<void> clearActiveUserId();
}

/// Device-backed secure session storage using Android Keystore / iOS Keychain.
class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _activeUserIdKey = 'budget_tracker_active_user_id';
  final FlutterSecureStorage _storage;

  @override
  Future<int?> readActiveUserId() async {
    final raw = await _storage.read(key: _activeUserIdKey);
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  @override
  Future<void> writeActiveUserId(int userId) {
    return _storage.write(key: _activeUserIdKey, value: userId.toString());
  }

  @override
  Future<void> clearActiveUserId() {
    return _storage.delete(key: _activeUserIdKey);
  }
}

/// In-memory session storage for isolated widget and unit tests.
class InMemorySessionStorage implements SessionStorage {
  int? _userId;

  @override
  Future<int?> readActiveUserId() async => _userId;

  @override
  Future<void> writeActiveUserId(int userId) async {
    _userId = userId;
  }

  @override
  Future<void> clearActiveUserId() async {
    _userId = null;
  }
}
