import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'paged.dart';

typedef Json = Map<String, dynamic>;

/// Sends requests and unpacks `{"data": ...}`. Throws only [ApiException].
///
/// `companyId` is for data of another company than the selected one, such as
/// an approval from the inbox. Without it, the selected company is used.
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(
    String path,
    T Function(Json data) parse, {
    String? companyId,
  }) => _run(
    () => _dio.get<dynamic>(path, options: _options(companyId: companyId)),
    (body) => parse(body['data'] as Json),
  );

  Future<List<T>> getList<T>(
    String path,
    T Function(Json item) parse, {
    String? companyId,
    Json query = const {},
  }) => _run(
    () => _dio.get<dynamic>(
      path,
      queryParameters: _used(query),
      options: _options(companyId: companyId),
    ),
    (body) => _items(body, parse),
  );

  /// Leaves out what is empty in [query].
  Future<Paged<T>> getPage<T>(
    String path,
    T Function(Json item) parse, {
    int page = 1,
    Json query = const {},
    String? companyId,
  }) => _run(
    () => _dio.get<dynamic>(
      path,
      queryParameters: {'page': page, ..._used(query)},
      options: _options(companyId: companyId),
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

  /// [public] is for requests made without being signed in. [onceKey] lets the
  /// server recognise the same request when it is sent again.
  Future<Json> post(
    String path, {
    Json? body,
    bool public = false,
    String? companyId,
    String? onceKey,
  }) => _run(
    () => _dio.post<dynamic>(
      path,
      data: body,
      options: _options(companyId: companyId, onceKey: onceKey, public: public),
    ),
    (reply) => reply['data'] as Json,
  );

  Future<Json> put(String path, {required Json body, String? companyId}) =>
      _run(
        () => _dio.put<dynamic>(
          path,
          data: body,
          options: _options(companyId: companyId),
        ),
        (reply) => reply['data'] as Json,
      );

  Future<void> delete(String path, {String? companyId}) => _run(
    () => _dio.delete<dynamic>(path, options: _options(companyId: companyId)),
    (_) {},
  );

  Future<void> upload(
    String path, {
    required String filePath,
    required String fileName,
    String? companyId,
  }) => _run(() async {
    final file = await MultipartFile.fromFile(filePath, filename: fileName);
    return _dio.post<dynamic>(
      path,
      data: FormData.fromMap({'file': file}),
      // A photo can take a while on mobile data.
      options: _options(companyId: companyId)
        ..sendTimeout = const Duration(minutes: 5)
        ..receiveTimeout = const Duration(minutes: 1),
    );
  }, (_) {});

  Future<Uint8List> download(String path, {String? companyId}) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: _options(companyId: companyId)
          ..responseType = ResponseType.bytes,
      );
      return Uint8List.fromList(response.data!);
    } on Object catch (error) {
      throw ApiException.from(error);
    }
  }

  static Options _options({
    String? companyId,
    String? onceKey,
    bool public = false,
  }) => Options(
    headers: {
      AuthInterceptor.companyHeader: ?companyId,
      'Idempotency-Key': ?onceKey,
    },
    extra: {if (public) AuthInterceptor.public: true},
  );

  static Json _used(Json query) => {
    for (final MapEntry(:key, :value) in query.entries)
      if (value != null && value != '' && value != false) key: value,
  };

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
