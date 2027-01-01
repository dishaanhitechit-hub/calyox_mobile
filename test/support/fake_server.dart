import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clayox_mobile/app.dart';
import 'package:clayox_mobile/core/app_config.dart';
import 'package:clayox_mobile/core/files/file_tools.dart';
import 'package:clayox_mobile/core/network/network_providers.dart';
import 'package:clayox_mobile/core/storage/session_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Reply = ({int status, Object? body});
typedef Route = FutureOr<Reply> Function(RequestOptions request);

Reply ok(Object? data) => (status: 200, body: {'data': data});

Reply page(List<Object?> items, {int number = 1, int? total}) => (
  status: 200,
  body: {
    'data': items,
    'meta': {'page': number, 'page_size': 25, 'total': total ?? items.length},
  },
);

Reply failure(
  int status,
  String code, {
  String message = 'x',
  Object? fields,
}) => (
  status: status,
  body: {
    'error': {
      'code': code,
      'message': message,
      'fields': fields,
      'correlation_id': 'ref-1',
    },
  },
);

Never offline(RequestOptions request) => throw DioException.connectionError(
  requestOptions: request,
  reason: 'offline',
);

/// Answers requests in place of the backend. Routes are `'GET /api/...'`.
/// Its sign-in works like the real one: each refresh token is replaced, and
/// the old one works only until the new access token is used.
class FakeServer implements HttpClientAdapter {
  FakeServer() {
    routes.addAll({
      'POST /api/auth/login': (_) => _newTokens(),
      'POST /api/auth/refresh': _refresh,
      'POST /api/auth/logout': (_) => ok({'ok': true}),
      'GET /api/auth/me': (_) => ok(me()),
      'GET /api/permissions/mine': (_) => ok(permissions()),
      'GET /api/approvals/inbox': (_) => page([]),
      'GET /api/projects': (_) => page([project(1), project(2)]),
    });
  }

  final Map<String, Route> routes = {};
  final List<RequestOptions> requests = [];
  int _generation = 0;
  String? _validAccess;
  String? _validRefresh;

  /// The token before, which works until the new access token is used.
  String? _unconfirmed;

  /// Ends the access token, as after 15 minutes.
  void expireAccess() => _validAccess = null;

  /// Ends the whole sign-in on the server.
  void endSession() => _validAccess = _validRefresh = _unconfirmed = null;

  /// A sign-in that was saved before the app started.
  String savedRefreshToken() => _validRefresh = 'refresh-saved';

  int count(String route) =>
      requests.where((item) => '${item.method} ${item.path}' == route).length;

  RequestOptions last(String route) =>
      requests.lastWhere((item) => '${item.method} ${item.path}' == route);

  Reply _newTokens() {
    _generation++;
    _validAccess = 'access-$_generation';
    _validRefresh = 'refresh-$_generation';
    return ok({
      'access_token': _validAccess,
      'refresh_token': _validRefresh,
      'expires_in': 900,
    });
  }

  Reply _refresh(RequestOptions request) {
    final sent = (request.data as Map)['refresh_token'];
    if (sent == _validRefresh || sent == _unconfirmed) {
      final previous = sent as String;
      final reply = _newTokens();
      _unconfirmed = previous;
      return reply;
    }
    endSession();
    return failure(401, 'SESSION_ENDED');
  }

  static const _public = {
    '/api/auth/login',
    '/api/auth/refresh',
    '/api/auth/logout',
    '/api/auth/forgot-password',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Keeps the headers as they were sent, because a retry changes them.
    requests.add(options.copyWith(headers: {...options.headers}));
    final route = routes['${options.method} ${options.path}'];
    final allowed =
        _public.contains(options.path) ||
        (_validAccess != null &&
            options.headers['Authorization'] == 'Bearer $_validAccess');
    if (allowed && !_public.contains(options.path)) _unconfirmed = null;
    final reply = !allowed
        ? failure(401, 'TOKEN_EXPIRED')
        : await route?.call(options) ?? failure(404, 'NOT_FOUND');
    if (reply.body case final List<int> bytes) {
      return ResponseBody.fromBytes(bytes, reply.status);
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryStore implements SessionStore {
  MemoryStore({this.token});

  String? token;
  Map<String, dynamic>? company;

  @override
  Future<String?> readRefreshToken() async => token;

  @override
  Future<void> writeRefreshToken(String value) async => token = value;

  @override
  Future<Map<String, dynamic>?> readCompany() async => company;

  @override
  Future<void> writeCompany(Map<String, dynamic>? value) async =>
      company = value;

  @override
  Future<void> clear() async => token = company = null;
}

Map<String, Object?> company(String id, {int projects = 1}) => {
  'id': id,
  'code': id.toUpperCase(),
  'name': 'Company $id',
  'is_company_admin': false,
  'projects': [
    for (var i = 1; i <= projects; i++)
      {'id': 'p$i', 'code': 'P$i', 'name': 'Project $i'},
  ],
};

Map<String, Object?> me({
  List<Object?>? companies,
  bool superAdmin = false,
  String id = 'u1',
}) => {
  'id': id,
  'email': 'ravi@example.com',
  'full_name': 'Ravi Sen',
  'phone': null,
  'is_super_admin': superAdmin,
  'companies': companies ?? [company('a')],
};

Map<String, Object?> permissions({
  List<String> company = const [],
  Map<String, List<String>> projects = const {},
}) => {
  'is_super_admin': false,
  'is_company_admin': false,
  'company': company,
  'projects': [
    for (final entry in projects.entries)
      {'project_id': entry.key, 'permissions': entry.value},
  ],
};

Map<String, Object?> project(int number) => {
  'id': 'p$number',
  'company_id': 'a',
  'code': 'P$number',
  'name': 'Project $number',
  'description': 'About project $number',
  'location': 'Kolkata',
  'start_date': '2026-04-01',
  'end_date': null,
  'is_active': true,
  'created_at': '2026-01-01T10:00:00+00:00',
  'row_version': 1,
};

ProviderContainer container(
  FakeServer server,
  MemoryStore store, {
  FakeFiles? files,
}) {
  final result = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      appConfigProvider.overrideWithValue(
        const AppConfig(apiUrl: 'https://test', appVersion: '1.2.3'),
      ),
      sessionStoreProvider.overrideWithValue(store),
      httpAdapterProvider.overrideWithValue(server),
      fileToolsProvider.overrideWithValue(files ?? FakeFiles()),
    ],
  );
  addTearDown(result.dispose);
  return result;
}

extension PumpApp on WidgetTester {
  /// Starts the whole app against [server].
  Future<ProviderContainer> pumpApp(
    FakeServer server,
    MemoryStore store, {
    FakeFiles? files,
  }) async {
    final scope = container(server, store, files: files);
    await pumpWidget(
      UncontrolledProviderScope(container: scope, child: const ClayoxApp()),
    );
    await pumpAndSettle();
    return scope;
  }

  /// Starts the app with a saved sign-in.
  Future<ProviderContainer> pumpSignedIn(
    FakeServer server, {
    FakeFiles? files,
  }) => pumpApp(
    server,
    MemoryStore(token: server.savedRefreshToken()),
    files: files,
  );

  /// Taps a text, after scrolling to it.
  Future<void> open(String text) async {
    final target = find.text(text);
    if (target.evaluate().isEmpty) {
      await scrollUntilVisible(
        target,
        200,
        scrollable: find
            .byWidgetPredicate(
              (item) =>
                  item is Scrollable &&
                  item.axisDirection == AxisDirection.down,
            )
            .last,
      );
    }
    await ensureVisible(target.last);
    await pumpAndSettle();
    await tap(target.last);
    await pumpAndSettle();
  }
}

/// The phone's camera and files.
class FakeFiles implements FileTools {
  PickedFile? photo;
  final List<String> opened = [];
  bool cleared = false;

  @override
  Future<PickedFile?> takePhoto() async => photo;

  @override
  Future<PickedFile?> chooseFile() async => photo;

  @override
  Future<bool> open(Uint8List bytes, String name) async {
    opened.add(name);
    return true;
  }

  @override
  Future<bool> save(Uint8List bytes, String name) async => true;

  @override
  Future<void> clear() async => cleared = true;
}
