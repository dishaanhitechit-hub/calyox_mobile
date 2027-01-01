import 'package:dio/dio.dart';

import '../authentication/session_tokens.dart';
import 'api_exception.dart';
import 'request_context.dart';

/// Adds the access token and the company to each request. When the server
/// answers 401, it refreshes the token once and sends the request again.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._tokens, this._context);

  /// Set in `Options.extra` for requests that need no sign-in, such as login.
  static const public = 'public';
  static const companyHeader = 'X-Company-Id';
  static const _epoch = 'epoch';
  static const _token = 'token';
  static const _repeated = 'repeated';

  final Dio _dio;
  final SessionTokens _tokens;
  final RequestContext _context;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[public] == true) return handler.next(options);

    // A request can name another company than the selected one, and a repeated
    // request keeps the company it was made for.
    final companyId = _context.companyId;
    if (companyId != null) {
      options.headers.putIfAbsent(companyHeader, () => companyId);
    }
    final epoch = options.extra[_epoch] ??= _tokens.epoch;
    try {
      final token = _tokens.accessToken ?? await _tokens.refresh();
      if (epoch != _tokens.epoch) throw ApiException.sessionEnded;
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[_token] = token;
    } on Object catch (error) {
      return handler.reject(_failure(options, error));
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (options.extra[public] == true || err.response == null) {
      return handler.next(err);
    }

    final sameSignIn = options.extra[_epoch] == _tokens.epoch;
    if (err.response?.statusCode != 401) {
      final error = ApiException.from(err);
      final companyId = options.headers[companyHeader];
      if (sameSignIn &&
          error.code == 'COMPANY_ACCESS_DENIED' &&
          companyId is String) {
        _context.onCompanyDenied?.call(companyId);
      }
      return handler.next(err);
    }

    // Never repeat a request with the tokens of the next person.
    if (!sameSignIn) {
      return handler.reject(_failure(options, ApiException.sessionEnded));
    }
    if (options.extra[_repeated] == true) {
      await _tokens.end(ApiException.sessionEnded);
      return handler.reject(_failure(options, ApiException.sessionEnded));
    }
    try {
      await _tokens.refresh(rejected: options.extra[_token] as String?);
      options.extra[_repeated] = true;
      // A form with a file can be sent only once, so send a copy.
      if (options.data case final FormData form) options.data = form.clone();
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on Object catch (error) {
      handler.reject(_failure(options, error));
    }
  }

  DioException _failure(RequestOptions options, Object error) =>
      error is DioException
      ? error
      : DioException(requestOptions: options, error: ApiException.from(error));
}
