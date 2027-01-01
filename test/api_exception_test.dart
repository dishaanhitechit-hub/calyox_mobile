import 'package:clayox_mobile/core/app_config.dart';
import 'package:clayox_mobile/core/network/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_server.dart';

ApiException fromReply(int status, Object? body, {String? retryAfter}) {
  final options = RequestOptions(path: '/x');
  return ApiException.from(
    DioException.badResponse(
      statusCode: status,
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: body,
        headers: Headers.fromMap({
          'retry-after': [?retryAfter],
        }),
      ),
    ),
  );
}

ApiException fromType(DioExceptionType type) => ApiException.from(
  DioException(requestOptions: RequestOptions(), type: type),
);

void main() {
  test('each status has its own kind', () {
    const kinds = {
      401: ApiErrorKind.unauthorized,
      403: ApiErrorKind.forbidden,
      404: ApiErrorKind.notFound,
      409: ApiErrorKind.conflict,
      422: ApiErrorKind.validation,
      426: ApiErrorKind.updateRequired,
      429: ApiErrorKind.tooManyRequests,
      500: ApiErrorKind.server,
      503: ApiErrorKind.server,
      400: ApiErrorKind.unexpected,
    };
    kinds.forEach((status, kind) {
      expect(fromReply(status, null).kind, kind, reason: '$status');
      expect(fromReply(status, null).message, isNotEmpty);
    });
  });

  test('keeps the code, message and reference of the server', () {
    final error = fromReply(
      409,
      failure(409, 'CODE_IN_USE', message: 'This code is used.').body,
    );
    expect(error.code, 'CODE_IN_USE');
    expect(error.message, 'This code is used.');
    expect(error.correlationId, 'ref-1');
  });

  test('reads the messages of fields and of lines', () {
    final reply = failure(
      422,
      'VALIDATION_ERROR',
      fields: {
        'email': ['Not valid.', 'Try again.'],
        'items.0.quantity': ['Too small.'],
      },
    );
    expect(fromReply(422, reply.body).fields, {
      'email': 'Not valid. Try again.',
      'items.0.quantity': 'Too small.',
    });
  });

  test('knows which answers mean that something newer must be read', () {
    bool outdated(String code) =>
        fromReply(409, failure(409, code).body).isOutdated;
    expect(outdated('CONFLICT'), isTrue);
    expect(outdated('REVISION_CHANGED'), isTrue);
    expect(outdated('DATA_CONFLICT'), isFalse);
    expect(outdated('QUANTITY_EXCEEDS_BALANCE'), isFalse);
  });

  test('hides technical server messages', () {
    final limit = failure(429, 'TOO_MANY_REQUESTS', message: '5 per 15 minute');
    expect(
      fromReply(429, limit.body, retryAfter: '900').message,
      'Too many tries. Please try again in 15 minutes.',
    );
    expect(
      fromReply(502, '<html>Bad gateway</html>').message,
      'Something went wrong on the server. Please try again later.',
    );
  });

  test('explains connection problems', () {
    final gone = fromType(DioExceptionType.connectionError);
    expect(gone.kind, ApiErrorKind.noConnection);
    expect(gone.isOffline, isTrue);
    expect(gone.message, contains('internet connection'));
    final slow = fromType(DioExceptionType.receiveTimeout);
    expect(slow.kind, ApiErrorKind.timeout);
    expect(slow.isOffline, isTrue);
  });

  test('an unknown failure never shows its details', () {
    final error = ApiException.from(StateError('secret'));
    expect(error.message, isNot(contains('secret')));
  });

  group('server address', () {
    String check(String url, {bool allowLocalHttp = true}) =>
        AppConfig.checkApiUrl(url, allowLocalHttp: allowLocalHttp);

    test('accepts https, and http only for a local server', () {
      expect(check('https://erp.example.com/'), 'https://erp.example.com');
      for (final host in ['localhost', '10.0.2.2', '192.168.1.5']) {
        expect(check('http://$host:5050'), 'http://$host:5050');
        expect(
          () => check('http://$host:5050', allowLocalHttp: false),
          throwsA(isA<ConfigError>()),
        );
      }
    });

    test('refuses plain http to other servers, and missing addresses', () {
      for (final url in [
        'http://erp.example.com',
        'http://10.evil.example.com',
        'ftp://localhost',
        'erp.example.com',
        '',
      ]) {
        expect(() => check(url), throwsA(isA<ConfigError>()), reason: url);
      }
    });
  });
}
