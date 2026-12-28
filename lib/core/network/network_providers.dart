import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_config.dart';
import '../authentication/session_tokens.dart';
import '../storage/session_store.dart';
import 'api_client.dart';
import 'auth_interceptor.dart';
import 'request_context.dart';

/// Set in `main()`.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider is set in main()'),
);

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => const SecureSessionStore(),
);

final requestContextProvider = Provider((ref) => RequestContext());

/// Tests replace this with a fake server.
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

Dio _createDio(Ref ref) {
  final config = ref.watch(appConfigProvider);
  final platform = defaultTargetPlatform == TargetPlatform.iOS
      ? 'iOS'
      : 'Android';
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      // Following one could send the token to another server.
      followRedirects: false,
      headers: {
        'Accept': Headers.jsonContentType,
        'X-App-Version': config.appVersion,
        // Shown in the list of signed-in devices.
        'User-Agent': 'Clayox/${config.appVersion} ($platform)',
      },
    ),
  );
  if (ref.watch(httpAdapterProvider) case final adapter?) {
    dio.httpClientAdapter = adapter;
  }
  ref.onDispose(dio.close);
  return dio;
}

final sessionTokensProvider = Provider(
  (ref) => SessionTokens(
    ref.watch(sessionStoreProvider),
    _createDio(ref)..options.connectTimeout = const Duration(seconds: 6),
    ref.watch(requestContextProvider),
  ),
);

// There is no log interceptor on purpose: it would print tokens and passwords.
final apiClientProvider = Provider((ref) {
  final dio = _createDio(ref);
  dio.interceptors.add(
    AuthInterceptor(
      dio,
      ref.watch(sessionTokensProvider),
      ref.watch(requestContextProvider),
    ),
  );
  return ApiClient(dio);
});
