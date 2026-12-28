import 'package:clayox_mobile/core/authentication/auth_controller.dart';
import 'package:clayox_mobile/core/authentication/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late MemoryStore store;

  setUp(() {
    server = FakeServer();
    store = MemoryStore();
  });

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      ' ravi@example.com ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret pass',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('sign in opens the dashboard', (tester) async {
    await tester.pumpApp(server, store);
    await signIn(tester);
    expect(find.textContaining('Ravi'), findsOneWidget);
    expect(find.text('Company a'), findsOneWidget);
    expect(server.last('POST /api/auth/login').data, {
      'email': 'ravi@example.com',
      'password': 'secret pass',
      'client': 'mobile',
    });
    expect(store.token, 'refresh-1');
  });

  testWidgets('empty fields are not sent', (tester) async {
    await tester.pumpApp(server, store);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in.'), findsNWidgets(2));
    expect(server.count('POST /api/auth/login'), 0);
  });

  testWidgets('a wrong password shows the message of the server', (
    tester,
  ) async {
    server.routes['POST /api/auth/login'] = (_) => failure(
      401,
      'LOGIN_FAILED',
      message: 'The email or password is wrong.',
    );
    await tester.pumpApp(server, store);
    await signIn(tester);
    expect(find.text('The email or password is wrong.'), findsOneWidget);
    expect(server.count('POST /api/auth/refresh'), 0);
  });

  testWidgets('a field error appears at its field, and can be corrected', (
    tester,
  ) async {
    final login = server.routes['POST /api/auth/login']!;
    server.routes['POST /api/auth/login'] = (_) => failure(
      422,
      'VALIDATION_ERROR',
      fields: {
        'json': {
          'email': ['Not a valid email address.'],
        },
      },
    );
    await tester.pumpApp(server, store);
    await signIn(tester);
    expect(find.text('Not a valid email address.'), findsOneWidget);
    server.routes['POST /api/auth/login'] = login;
    await signIn(tester);
    expect(find.text('Company a'), findsOneWidget);
  });

  testWidgets('forgot password gives the same answer for every email', (
    tester,
  ) async {
    server.routes['POST /api/auth/forgot-password'] = (_) => ok({'ok': true});
    await tester.pumpApp(server, store);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'a@example.com');
    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);
    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('with several companies the person chooses one', (tester) async {
    server.routes['GET /api/auth/me'] = (_) =>
        ok(me(companies: [company('a'), company('b')]));
    await tester.pumpApp(server, store);
    await signIn(tester);
    expect(find.text('Choose a company'), findsOneWidget);
    await tester.tap(find.text('Company b'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ravi'), findsOneWidget);
    expect(
      server.last('GET /api/permissions/mine').headers['X-Company-Id'],
      'b',
    );
    expect(store.company?['id'], 'b');
  });

  testWidgets('a Super Admin chooses from all companies', (tester) async {
    server.routes['GET /api/auth/me'] = (_) =>
        ok(me(companies: [], superAdmin: true));
    server.routes['GET /api/companies'] = (_) => page([company('z')]);
    await tester.pumpApp(server, store);
    await signIn(tester);
    await tester.tap(find.text('Company z'));
    await tester.pumpAndSettle();
    expect(find.text('Z · Super Admin'), findsOneWidget);
  });

  testWidgets('without a company there is an explanation', (tester) async {
    server.routes['GET /api/auth/me'] = (_) => ok(me(companies: []));
    await tester.pumpApp(server, store);
    await signIn(tester);
    expect(find.text('No company yet'), findsOneWidget);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('the saved sign-in and company are used at the next start', (
    tester,
  ) async {
    server.routes['GET /api/auth/me'] = (_) =>
        ok(me(companies: [company('a'), company('b')]));
    store
      ..token = server.savedRefreshToken()
      ..company = {'user_id': 'u1', 'id': 'b', 'code': 'B', 'name': 'Old'};
    await tester.pumpApp(server, store);
    expect(find.text('Company b'), findsOneWidget);
  });

  testWidgets("another person's saved company is ignored", (tester) async {
    server.routes['GET /api/auth/me'] = (_) =>
        ok(me(companies: [company('a'), company('b')]));
    store
      ..token = server.savedRefreshToken()
      ..company = {'user_id': 'u2', 'id': 'b', 'code': 'B', 'name': 'B'};
    await tester.pumpApp(server, store);
    expect(find.text('Choose a company'), findsOneWidget);
  });

  testWidgets('starting without a connection keeps the sign-in', (
    tester,
  ) async {
    final refresh = server.routes['POST /api/auth/refresh']!;
    server.routes['POST /api/auth/refresh'] = offline;
    store.token = server.savedRefreshToken();
    await tester.pumpApp(server, store);
    expect(find.text('No connection'), findsOneWidget);
    expect(store.token, isNotNull);
    server.routes['POST /api/auth/refresh'] = refresh;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Company a'), findsOneWidget);
  });

  testWidgets('an ended session leads to sign-in with the reason', (
    tester,
  ) async {
    store.token = server.savedRefreshToken();
    await tester.pumpApp(server, store);
    server.endSession();
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your sign-in has ended'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(store.token, isNull);
  });

  testWidgets('losing access to a company goes back to the chooser', (
    tester,
  ) async {
    var companies = [company('a'), company('b'), company('c')];
    server.routes['GET /api/auth/me'] = (_) => ok(me(companies: companies));
    store
      ..token = server.savedRefreshToken()
      ..company = {'user_id': 'u1', 'id': 'a', 'code': 'A', 'name': 'A'};
    final scope = await tester.pumpApp(server, store);
    companies = companies.sublist(1);
    server.routes['GET /api/projects'] = (_) =>
        failure(403, 'COMPANY_ACCESS_DENIED');
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a company'), findsOneWidget);
    expect((scope.read(authControllerProvider) as SignedIn).company, isNull);
  });
}
