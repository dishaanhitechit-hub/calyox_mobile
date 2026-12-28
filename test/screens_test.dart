import 'package:clayox_mobile/modules/profile/data/signed_in_device.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_server.dart';

Map<String, Object?> device(String id, {bool current = false}) => {
  'id': id,
  'client': current ? 'mobile' : 'web',
  'ip_address': '10.1.1.1',
  'user_agent': current
      ? 'Clayox/1.0.0 (Android)'
      : 'Mozilla/5.0 (Windows NT 10.0) Chrome/150 Safari/537.36',
  'created_at': '2026-01-01T10:00:00+00:00',
  'refreshed_at': '2026-01-01T10:00:00+00:00',
  'is_current': current,
};

void main() {
  late FakeServer server;

  setUp(() => server = FakeServer());

  Future<void> open(WidgetTester tester, String text) async {
    final target = find.text(text);
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  group('dashboard', () {
    testWidgets('shows a few projects and leads to all of them', (
      tester,
    ) async {
      server.routes['GET /api/auth/me'] = (_) =>
          ok(me(companies: [company('a', projects: 7)]));
      await tester.pumpSignedIn(server);
      expect(find.text('Project 5'), findsOneWidget);
      expect(find.text('Project 6'), findsNothing);
      expect(find.text('Switch'), findsNothing);
      await open(tester, 'See all 7 projects');
      expect(find.text('My projects'), findsOneWidget);
    });

    testWidgets('pull to refresh loads the projects again', (tester) async {
      await tester.pumpSignedIn(server);
      server.routes['GET /api/auth/me'] = (_) =>
          ok(me(companies: [company('a', projects: 3)]));
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Project 3'), findsOneWidget);
    });
  });

  group('projects', () {
    testWidgets('loads the next page near the end of the list', (tester) async {
      server.routes['GET /api/projects'] = (request) {
        final number = request.queryParameters['page'] as int;
        final first = (number - 1) * 25 + 1;
        return page(
          [for (var i = first; i < first + 25 && i <= 30; i++) project(i)],
          number: number,
          total: 30,
        );
      };
      await tester.pumpSignedIn(server);
      await open(tester, 'Projects');
      expect(server.count('GET /api/projects'), 1);
      await tester.scrollUntilVisible(
        find.text('Project 30'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(server.count('GET /api/projects'), 2);
    });

    testWidgets('a failed next page keeps the list and can be retried', (
      tester,
    ) async {
      var broken = true;
      server.routes['GET /api/projects'] = (request) {
        final number = request.queryParameters['page'] as int;
        if (number == 2 && broken) return failure(500, 'SERVER_ERROR');
        return page([project(number)], number: number, total: 26);
      };
      await tester.pumpSignedIn(server);
      await open(tester, 'Projects');
      expect(find.text('Project 1'), findsOneWidget);
      expect(server.count('GET /api/projects'), 2);
      broken = false;
      await open(tester, 'Try again');
      expect(find.text('Project 2'), findsOneWidget);
    });

    testWidgets('search asks the server once, after typing stops', (
      tester,
    ) async {
      server.routes['GET /api/projects'] = (request) =>
          request.queryParameters['q'] == null ? page([project(1)]) : page([]);
      await tester.pumpSignedIn(server);
      await open(tester, 'Projects');
      await tester.enterText(find.byType(TextField), 'dep');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'depot ');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('No project matches your search'), findsOneWidget);
      expect(server.count('GET /api/projects'), 2);
      expect(server.last('GET /api/projects').queryParameters['q'], 'depot');
    });

    testWidgets('an error can be retried', (tester) async {
      final works = server.routes['GET /api/projects']!;
      server.routes['GET /api/projects'] = offline;
      await tester.pumpSignedIn(server);
      await open(tester, 'Projects');
      expect(find.text('No connection'), findsOneWidget);
      server.routes['GET /api/projects'] = works;
      await open(tester, 'Try again');
      expect(find.text('Project 1'), findsOneWidget);
    });

    testWidgets('details show members only with the right', (tester) async {
      server.routes['GET /api/projects/p1'] = (_) => ok(project(1));
      server.routes['GET /api/projects/p1/members'] = (_) => ok([
        {'full_name': 'Meera Das', 'email': 'm@example.com', 'job_title': null},
      ]);
      await tester.pumpSignedIn(server);
      await open(tester, 'Project 1');
      expect(find.text('1 Apr 2026'), findsOneWidget);
      expect(find.text('End date'), findsNothing);
      expect(find.text('Members'), findsNothing);
      expect(server.count('GET /api/projects/p1/members'), 0);

      server.routes['GET /api/permissions/mine'] = (_) => ok(
        permissions(
          projects: {
            'p1': ['projects.configure'],
          },
        ),
      );
      await tester.fling(
        find.byType(CustomScrollView).last,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Meera Das'), findsOneWidget);
    });

    testWidgets('a removed project says so', (tester) async {
      await tester.pumpSignedIn(server);
      await open(tester, 'Project 1');
      expect(find.text('Not found'), findsOneWidget);
    });
  });

  group('profile', () {
    testWidgets('changing the password', (tester) async {
      server.routes['POST /api/auth/change-password'] = (request) =>
          (request.data as Map)['current_password'] == 'right'
          ? ok({'ok': true})
          : failure(
              422,
              'VALIDATION_ERROR',
              fields: {
                'current_password': ['This password is wrong.'],
              },
            );
      await tester.pumpSignedIn(server);
      await open(tester, 'Profile');
      await open(tester, 'Change password');
      Future<void> fill(String current, String next, String again) async {
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), current);
        await tester.enterText(fields.at(1), next);
        await tester.enterText(fields.at(2), again);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }

      await fill('wrong', 'new password', 'other');
      expect(find.textContaining('not the same'), findsOneWidget);
      expect(server.count('POST /api/auth/change-password'), 0);
      await fill('wrong', 'new password', 'new password');
      expect(find.text('This password is wrong.'), findsOneWidget);
      await fill('right', 'new password', 'new password');
      expect(find.textContaining('Your password is changed'), findsOneWidget);
      expect(find.text('Signed-in devices'), findsOneWidget);
    });

    testWidgets('another device can be signed out, this one not', (
      tester,
    ) async {
      final devices = [device('s1', current: true), device('s2')];
      server.routes['GET /api/auth/sessions'] = (_) => ok([...devices]);
      server.routes['DELETE /api/auth/sessions/s2'] = (_) {
        devices.removeLast();
        return ok({'ok': true});
      };
      await tester.pumpSignedIn(server);
      await open(tester, 'Profile');
      await open(tester, 'Signed-in devices');
      expect(find.text('Clayox app on Android'), findsOneWidget);
      expect(find.text('Chrome on Windows'), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(find.text('Chrome on Windows'), findsNothing);
      expect(find.text('This device'), findsOneWidget);
    });

    testWidgets('log out tells the server and forgets the sign-in', (
      tester,
    ) async {
      final store = MemoryStore(token: server.savedRefreshToken());
      await tester.pumpApp(server, store);
      await open(tester, 'Profile');
      await open(tester, 'Log out');
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(server.last('POST /api/auth/logout').data, {
        'refresh_token': 'refresh-1',
      });
      expect(store.token, isNull);
    });

    testWidgets('log out works without a connection', (tester) async {
      server.routes['POST /api/auth/logout'] = offline;
      await tester.pumpSignedIn(server);
      await open(tester, 'Profile');
      await open(tester, 'Log out');
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('signed out on this phone'), findsOneWidget);
    });

    testWidgets('log out everywhere stays signed in when it fails', (
      tester,
    ) async {
      server.routes['POST /api/auth/logout-all'] = offline;
      await tester.pumpSignedIn(server);
      await open(tester, 'Profile');
      await open(tester, 'Log out everywhere');
      await tester.tap(find.text('Log out everywhere').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Cannot reach the server'), findsOneWidget);
      server.routes['POST /api/auth/logout-all'] = (_) => ok({'ok': true});
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await open(tester, 'Log out everywhere');
      await tester.tap(find.text('Log out everywhere').last);
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('large text fits on a small ${brightness.name} screen', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      server.routes['GET /api/projects/p1'] = (_) => ok(project(1));
      server.routes['GET /api/auth/sessions'] = (_) =>
          ok([device('s1', current: true), device('s2')]);
      server.routes['GET /api/auth/me'] = (_) =>
          ok(me(companies: [company('a', projects: 7), company('b')]));

      // An overflow anywhere fails the test.
      final store = MemoryStore();
      await tester.pumpApp(server, store);
      expect(find.text('Sign in'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'ravi@example.com');
      await tester.enterText(fields.last, 'secret');
      await open(tester, 'Sign in');
      await open(tester, 'Company a');
      await open(tester, 'Project 1');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await open(tester, 'Projects');
      await open(tester, 'Profile');
      await open(tester, 'Signed-in devices');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await open(tester, 'Change password');
      expect(find.text('New password again'), findsOneWidget);
    });
  }

  test('device names', () {
    String name(String client, String agent) => SignedInDevice.fromJson({
      ...device('x'),
      'client': client,
      'user_agent': agent,
    }).name;
    expect(
      name('mobile', 'Clayox/1.0.0 (iOS)'),
      'Clayox app on iPhone or iPad',
    );
    expect(
      name('web', 'Mozilla/5.0 (Macintosh; Intel Mac OS X) Safari'),
      'Safari on Mac',
    );
    expect(name('web', ''), 'Web browser');
  });
}
