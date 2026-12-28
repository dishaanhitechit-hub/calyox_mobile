import 'package:dio/dio.dart';

enum ApiErrorKind {
  noConnection,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  tooManyRequests,
  updateRequired,
  server,
  cancelled,
  unexpected,
}

/// The only error type that leaves the network layer.
class ApiException implements Exception {
  const ApiException(
    this.kind,
    this.message, {
    this.code,
    this.fields = const {},
    this.correlationId,
  });

  final ApiErrorKind kind;

  /// Ready to show to the user.
  final String message;

  /// The server's own code, such as `COMPANY_ACCESS_DENIED`.
  final String? code;

  /// Messages per form field, such as `{'email': 'Not a valid email.'}`.
  final Map<String, String> fields;

  /// Helps support staff to find the request in the server log.
  final String? correlationId;

  /// True when no answer came back at all.
  bool get isOffline =>
      kind == ApiErrorKind.noConnection || kind == ApiErrorKind.timeout;

  static const sessionEnded = ApiException(
    ApiErrorKind.unauthorized,
    'Your sign-in has ended. Please sign in again.',
    code: 'SESSION_ENDED',
  );

  static const _unexpected = ApiException(
    ApiErrorKind.unexpected,
    'Something went wrong. Please try again.',
  );

  factory ApiException.from(Object error) => switch (error) {
    ApiException() => error,
    DioException(error: final ApiException inner) => inner,
    DioException() => ApiException._fromDio(error),
    _ => _unexpected,
  };

  factory ApiException._fromDio(DioException error) {
    if (error.response case final response?) {
      return ApiException._fromResponse(response);
    }
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => const ApiException(
        ApiErrorKind.timeout,
        'The server is taking too long to answer. Please try again.',
      ),
      DioExceptionType.cancel => const ApiException(
        ApiErrorKind.cancelled,
        'The request was cancelled.',
      ),
      DioExceptionType.badCertificate => const ApiException(
        ApiErrorKind.unexpected,
        'The connection to the server is not secure, so it was stopped.',
      ),
      _ => const ApiException(
        ApiErrorKind.noConnection,
        'Cannot reach the server. Check your internet connection and try '
        'again.',
      ),
    };
  }

  factory ApiException._fromResponse(Response<dynamic> response) {
    final body = response.data;
    final error = body is Map ? body['error'] : null;
    final details = error is Map ? error : const <dynamic, dynamic>{};
    final status = response.statusCode ?? 0;
    final kind = _kindOf(status);
    final sent = details['message'];
    // These say more than the server's text, which can be technical.
    final replaced = switch (kind) {
      ApiErrorKind.tooManyRequests => _waitMessage(response),
      ApiErrorKind.server =>
        'Something went wrong on the server. Please try again later.',
      ApiErrorKind.updateRequired =>
        'This version of the app is too old. Please update it.',
      _ => null,
    };
    return ApiException(
      kind,
      replaced ??
          (sent is String && sent.isNotEmpty ? sent : _defaultMessage(kind)),
      code: details['code'] is String ? details['code'] as String : null,
      fields: _flatten(details['fields']),
      correlationId: details['correlation_id'] is String
          ? details['correlation_id'] as String
          : null,
    );
  }

  static ApiErrorKind _kindOf(int status) => switch (status) {
    401 => ApiErrorKind.unauthorized,
    403 => ApiErrorKind.forbidden,
    404 => ApiErrorKind.notFound,
    409 => ApiErrorKind.conflict,
    422 => ApiErrorKind.validation,
    426 => ApiErrorKind.updateRequired,
    429 => ApiErrorKind.tooManyRequests,
    >= 500 => ApiErrorKind.server,
    _ => ApiErrorKind.unexpected,
  };

  static String _defaultMessage(ApiErrorKind kind) => switch (kind) {
    ApiErrorKind.unauthorized => 'Please sign in.',
    ApiErrorKind.forbidden => 'You do not have permission to do this.',
    ApiErrorKind.notFound => 'This was not found. It may have been removed.',
    ApiErrorKind.conflict =>
      'This was changed by someone else. Reload and try again.',
    ApiErrorKind.validation => 'Some fields are not valid.',
    _ => _unexpected.message,
  };

  static String _waitMessage(Response<dynamic> response) {
    final seconds = int.tryParse(
      response.headers['retry-after']?.firstOrNull ?? '',
    );
    if (seconds == null || seconds <= 0) {
      return 'Too many tries. Please wait a little and try again.';
    }
    final minutes = (seconds / 60).ceil();
    return 'Too many tries. Please try again in '
        '${minutes == 1 ? 'one minute' : '$minutes minutes'}.';
  }

  /// The server sends `{"email": [..]}` from its own rules, but
  /// `{"json": {"email": [..]}}` when the request format is wrong.
  static Map<String, String> _flatten(Object? fields) {
    final result = <String, String>{};
    void walk(Object? value, String path) {
      switch (value) {
        case Map():
          value.forEach((key, inner) {
            final outer = path.isEmpty && const {'json', 'query'}.contains(key);
            walk(inner, outer ? '' : (path.isEmpty ? '$key' : '$path.$key'));
          });
        case List() when value.isNotEmpty:
          result[path] = value.join(' ');
        case String() when value.isNotEmpty:
          result[path] = value;
      }
    }

    walk(fields, '');
    return result;
  }

  @override
  String toString() => 'ApiException(${kind.name}, $code)';
}
