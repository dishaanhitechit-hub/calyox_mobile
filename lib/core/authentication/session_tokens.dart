import 'package:dio/dio.dart';

import '../network/api_exception.dart';
import '../network/request_context.dart';
import '../storage/session_store.dart';

/// Holds the access token in memory and the refresh token in secure storage.
///
/// Each refresh token works once, and using an old one more than 10 seconds
/// later ends the session. So there is only ever one refresh at a time, and
/// the new token is saved before anything uses it.
class SessionTokens {
  SessionTokens(this._store, this._dio, this._context);

  final SessionStore _store;
  final Dio _dio;
  final RequestContext _context;

  String? _access;
  Future<String>? _refreshing;
  int _epoch = 0;

  String? get accessToken => _access;

  /// Changes at each sign-in and sign-out, so a slow answer that belongs to
  /// the previous person can be recognised.
  int get epoch => _epoch;

  /// Stores the tokens of a new sign-in.
  Future<void> start(Map<String, dynamic> data) async {
    _epoch++;
    _refreshing = null;
    _access = null;
    final epoch = _epoch;
    await _store.writeRefreshToken(data['refresh_token'] as String);
    if (epoch == _epoch) _access = data['access_token'] as String;
  }

  /// Forgets the sign-in on this device.
  Future<void> clear() {
    _epoch++;
    _refreshing = null;
    _access = null;
    return _store.clear();
  }

  /// Returns a new access token. All callers share one refresh. A caller whose
  /// [rejected] token was already replaced gets the current one.
  Future<String> refresh({String? rejected}) {
    final current = _access;
    if (current != null && current != rejected) return Future.value(current);
    final epoch = _epoch;
    return _refreshing ??= _refresh(epoch).whenComplete(() {
      if (epoch == _epoch) _refreshing = null;
    });
  }

  /// Ends the sign-in because the server refused it.
  Future<void> end(ApiException reason) async {
    await clear();
    _context.onSessionEnded?.call(reason);
  }

  Future<String> _refresh(int epoch) async {
    final old = await _store.readRefreshToken();
    if (epoch != _epoch) throw ApiException.sessionEnded;
    if (old == null) {
      await end(ApiException.sessionEnded);
      throw ApiException.sessionEnded;
    }

    final Map<String, dynamic> data;
    try {
      data = await _exchange(old);
    } on ApiException catch (error) {
      if (error.kind != ApiErrorKind.unauthorized) rethrow;
      if (epoch == _epoch) await end(ApiException.sessionEnded);
      throw ApiException.sessionEnded;
    }

    if (epoch != _epoch) throw ApiException.sessionEnded;
    await _store.writeRefreshToken(data['refresh_token'] as String);
    if (epoch != _epoch) throw ApiException.sessionEnded;
    return _access = data['access_token'] as String;
  }

  /// If the answer gets lost, the server has already replaced the token. It
  /// accepts the old one for 10 more seconds, so try again straight away.
  Future<Map<String, dynamic>> _exchange(String token) async {
    try {
      return await _post(token);
    } on ApiException catch (error) {
      if (!error.isOffline) rethrow;
      return _post(token);
    }
  }

  Future<Map<String, dynamic>> _post(String token) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/auth/refresh',
        data: {'refresh_token': token},
        options: Options(
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      return (response.data as Map)['data'] as Map<String, dynamic>;
    } on Object catch (error) {
      throw ApiException.from(error);
    }
  }
}
