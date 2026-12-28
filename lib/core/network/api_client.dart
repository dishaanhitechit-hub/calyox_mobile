import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'paged.dart';

typedef Json = Map<String, dynamic>;

/// Sends requests and unpacks `{"data": ...}`. Throws only [ApiException].
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  static final _public = Options(extra: {AuthInterceptor.public: true});

  Future<T> get<T>(String path, T Function(Json data) parse) => _run(
    () => _dio.get<dynamic>(path),
    (body) => parse(body['data'] as Json),
  );

  Future<List<T>> getList<T>(String path, T Function(Json item) parse) =>
      _run(() => _dio.get<dynamic>(path), (body) => _items(body, parse));

  Future<Paged<T>> getPage<T>(
    String path,
    T Function(Json item) parse, {
    required int page,
    String search = '',
  }) => _run(
    () => _dio.get<dynamic>(
      path,
      queryParameters: {'page': page, if (search.isNotEmpty) 'q': search},
    ),
    (body) {
      final meta = body['meta'] as Json;
      return Paged(
        items: _items(body, parse),
        page: meta['page'] as int,
        pageSize: meta['page_size'] as int,
        total: meta['total'] as int,
      );
    },
  );

  /// [public] is for requests made without being signed in.
  Future<Json> post(String path, {Json? body, bool public = false}) => _run(
    () =>
        _dio.post<dynamic>(path, data: body, options: public ? _public : null),
    (reply) => reply['data'] as Json,
  );

  Future<void> delete(String path) =>
      _run(() => _dio.delete<dynamic>(path), (_) {});

  static List<T> _items<T>(Json body, T Function(Json item) parse) => [
    for (final item in body['data'] as List) parse(item as Json),
  ];

  static Future<T> _run<T>(
    Future<Response<dynamic>> Function() send,
    T Function(Json body) parse,
  ) async {
    try {
      return parse((await send()).data as Json);
    } on Object catch (error) {
      throw ApiException.from(error);
    }
  }
}
