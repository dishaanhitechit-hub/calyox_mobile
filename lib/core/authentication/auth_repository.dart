import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/network_providers.dart';
import 'me.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  /// Returns the tokens. The refresh token is in the reply only for mobile.
  Future<Json> login(String email, String password) => _api.post(
    '/api/auth/login',
    public: true,
    body: {'email': email, 'password': password, 'client': 'mobile'},
  );

  Future<Me> me() => _api.get('/api/auth/me', Me.fromJson);

  /// Works with the refresh token alone, even after the access token expired.
  Future<void> logout(String refreshToken) => _api.post(
    '/api/auth/logout',
    public: true,
    body: {'refresh_token': refreshToken},
  );

  Future<void> logoutAll() => _api.post('/api/auth/logout-all');

  Future<void> forgotPassword(String email) => _api.post(
    '/api/auth/forgot-password',
    public: true,
    body: {'email': email},
  );
}

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);
