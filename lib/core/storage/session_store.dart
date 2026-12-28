import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// What the app remembers between starts: the refresh token and the company.
abstract interface class SessionStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);
  Future<Map<String, dynamic>?> readCompany();
  Future<void> writeCompany(Map<String, dynamic>? company);

  /// Forgets everything about the signed-in person.
  Future<void> clear();
}

/// Keeps the values in the iOS Keychain or behind the Android Keystore.
class SecureSessionStore implements SessionStore {
  const SecureSessionStore([
    this._storage = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  ]);

  static const _token = 'refresh_token';
  static const _company = 'selected_company';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readRefreshToken() => _read(_token);

  @override
  Future<void> writeRefreshToken(String token) =>
      _storage.write(key: _token, value: token);

  @override
  Future<Map<String, dynamic>?> readCompany() async {
    final text = await _read(_company);
    if (text == null) return null;
    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeCompany(Map<String, dynamic>? company) => company == null
      ? _storage.delete(key: _company)
      : _storage.write(key: _company, value: jsonEncode(company));

  @override
  Future<void> clear() async {
    await _storage.delete(key: _token);
    await _storage.delete(key: _company);
  }

  /// A value that can no longer be decrypted is the same as no value: the
  /// person signs in again.
  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException {
      return null;
    }
  }
}
