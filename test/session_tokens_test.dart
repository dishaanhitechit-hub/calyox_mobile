import 'dart:async';
import 'dart:io';

import 'package:clayox_mobile/core/authentication/session_tokens.dart';
import 'package:clayox_mobile/core/network/api_client.dart';
import 'package:clayox_mobile/core/network/api_exception.dart';
import 'package:clayox_mobile/core/network/network_providers.dart';
import 'package:clayox_mobile/core/network/request_context.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late MemoryStore store;
  late ApiClient api;
  late SessionTokens tokens;
  late RequestContext context;
  late List<ApiException> ended;

  setUp(() {
    server = FakeServer();
    store = MemoryStore(token: server.savedRefreshToken());
    final scope = container(server, store);
    api = scope.read(apiClientProvider);
    tokens = scope.read(sessionTokensProvider);
    context = scope.read(requestContextProvider);
    ended = [];
    context.onSessionEnded = ended.add;
  });

  Future<void> load() => api.get('/api/auth/me', (data) => data);

  final throwsSessionEnded = throwsA(
    isA<ApiException>().having((e) => e.code, 'code', 'SESSION_ENDED'),
  );

  test('gets an access token before the first request', () async {
    await load();
    expect(server.count('POST /api/auth/refresh'), 1);
    expect(server.count('GET /api/auth/me'), 1);
    expect(store.token, 'refresh-1');
  });

  test('refreshes once after a 401 and repeats the request', () async {
    await load();
    server.expireAccess();
    await load();
    expect(server.count('POST /api/auth/refresh'), 2);
    expect(server.count('GET /api/auth/me'), 3);
    expect(ended, isEmpty);
  });

  test('many requests that fail at once share one refresh', () async {
    await load();
    server.expireAccess();
    await Future.wait([for (var i = 0; i < 8; i++) load()]);
    expect(server.count('POST /api/auth/refresh'), 2);
    expect(server.count('GET /api/auth/me'), 1 + 8 + 8);
    expect(store.token, 'refresh-2');
    expect(ended, isEmpty);
  });

  test('a late 401 for a replaced token does not refresh again', () async {
    await load();
    final gate = Completer<void>();
    server.routes['GET /api/projects'] = (_) async {
      if (!gate.isCompleted) {
        await gate.future;
        return failure(401, 'TOKEN_EXPIRED');
      }
      return page([]);
    };
    final slow = api.getPage('/api/projects', (item) => item, page: 1);
    await pumpEventQueue();
    server.expireAccess();
    await load();
    gate.complete();
    await slow;
    expect(server.count('POST /api/auth/refresh'), 2);
  });

  test('saves the new refresh token before using the access token', () async {
    final saving = Completer<void>();
    final slowStore = _SlowStore(store.token, saving.future);
    final scope = container(server, slowStore);
    final request = scope
        .read(apiClientProvider)
        .get('/api/auth/me', (data) => data);
    await pumpEventQueue();
    expect(server.count('POST /api/auth/refresh'), 1);
    expect(server.count('GET /api/auth/me'), 0);
    saving.complete();
    await request;
    expect(slowStore.token, 'refresh-1');
    expect(server.count('GET /api/auth/me'), 1);
  });

  test('a refused refresh ends the sign-in once for all requests', () async {
    await load();
    server.endSession();
    await Future.wait([
      for (var i = 0; i < 5; i++) expectLater(load(), throwsSessionEnded),
    ]);
    expect(ended, hasLength(1));
    expect(store.token, isNull);
    expect(tokens.accessToken, isNull);
  });

  test('a request is repeated only once', () async {
    server.routes['GET /api/projects'] = (_) => failure(401, 'TOKEN_EXPIRED');
    await expectLater(
      api.getPage('/api/projects', (item) => item, page: 1),
      throwsSessionEnded,
    );
    expect(server.count('GET /api/projects'), 2);
    expect(ended, hasLength(1));
  });

  test('no connection during a refresh keeps the sign-in', () async {
    server.routes['POST /api/auth/refresh'] = offline;
    await expectLater(
      load(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noConnection,
        ),
      ),
    );
    expect(store.token, 'refresh-saved');
    expect(ended, isEmpty);
    expect(server.count('POST /api/auth/refresh'), 1);
  });

  test('a lost answer to a refresh does not sign the person out', () async {
    final refresh = server.routes['POST /api/auth/refresh']!;
    server.routes['POST /api/auth/refresh'] = (request) async {
      await refresh(request);
      return offline(request);
    };
    await expectLater(load(), throwsA(isA<ApiException>()));
    expect(store.token, 'refresh-saved');

    server.routes['POST /api/auth/refresh'] = refresh;
    await load();
    expect(ended, isEmpty);
    expect(store.token, 'refresh-2');
  });

  test('a file is sent again after a refresh', () async {
    final folder = Directory.systemTemp.createTempSync();
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/bill.txt')..writeAsStringSync('hello');
    server.routes['POST /api/files'] = (_) => ok({'ok': true});
    await load();
    server.expireAccess();
    await api.upload('/api/files', filePath: file.path, fileName: 'bill.txt');
    expect(server.count('POST /api/files'), 2);
  });

  test('signing out during a refresh throws its new tokens away', () async {
    final gate = Completer<void>();
    final refresh = server.routes['POST /api/auth/refresh']!;
    server.routes['POST /api/auth/refresh'] = (request) async {
      await gate.future;
      return refresh(request);
    };
    final request = expectLater(load(), throwsSessionEnded);
    await pumpEventQueue();
    await tokens.clear();
    gate.complete();
    await request;
    expect(store.token, isNull);
    expect(tokens.accessToken, isNull);
  });

  test('a request of the last person is not repeated for the next', () async {
    await load();
    final gate = Completer<void>();
    server.routes['POST /api/work'] = (_) async {
      await gate.future;
      return failure(401, 'SESSION_ENDED');
    };
    final request = expectLater(api.post('/api/work'), throwsSessionEnded);
    await pumpEventQueue();
    await tokens.start(await api.post('/api/auth/login', public: true));
    gate.complete();
    await request;
    expect(server.count('POST /api/work'), 1);
    expect(tokens.accessToken, isNotNull);
    expect(ended, isEmpty);
  });

  test(
    'sends the company and version, and keeps the company on retry',
    () async {
      context.companyId = 'a';
      await load();
      server.expireAccess();
      final refresh = server.routes['POST /api/auth/refresh']!;
      server.routes['POST /api/auth/refresh'] = (request) {
        context.companyId = 'b';
        return refresh(request);
      };
      await load();
      final sent = server.requests.where((item) => item.path == '/api/auth/me');
      expect(sent.map((item) => item.headers['X-Company-Id']).toSet(), {'a'});
      expect(sent.last.headers['X-App-Version'], '1.2.3');
    },
  );

  test('a request can name another company', () async {
    context.companyId = 'a';
    await api.get('/api/auth/me', (data) => data, companyId: 'b');
    expect(server.last('GET /api/auth/me').headers['X-Company-Id'], 'b');
    expect(context.companyId, 'a');
  });

  test('public requests carry no token', () async {
    await load();
    await api.post('/api/auth/login', public: true);
    final sent = server.last('POST /api/auth/login');
    expect(sent.headers.containsKey('Authorization'), isFalse);
  });
}

class _SlowStore extends MemoryStore {
  _SlowStore(String? token, this._wait) : super(token: token);

  final Future<void> _wait;

  @override
  Future<void> writeRefreshToken(String value) async {
    await _wait;
    await super.writeRefreshToken(value);
  }
}
